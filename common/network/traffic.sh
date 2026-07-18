#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# File        : traffic.sh
# Type        : Library
# Description : High-level traffic generation and replay facade.
#
# Responsibilities
#   - Expose framework-facing traffic APIs
#   - Resolve replay configuration
#   - Coordinate remote replay execution
#   - Preserve replay artifacts in the active run directory
#   - Delegate replay parsing and verification to tcpreplay services
#
###############################################################################

source "${CORE_DIR}/utils.sh"
source "${REMOTE_DIR}/nodes.sh"
source "${NETWORK_DIR}/tcpreplay.sh"

framework_init

###############################################################################
# Module State
###############################################################################

TRAFFIC_LAST_REPLAY_OUTPUT=""

readonly _TRAFFIC_PASS="PASS"
readonly _TRAFFIC_FAIL="FAIL"

###############################################################################
# Internal Helpers
###############################################################################

###############################################################################
# _traffic_quote
#
# Description:
#   Quote a single shell argument safely for remote execution.
#
# Arguments:
#   $1 = value to quote
#
# Output:
#   Shell-quoted argument.
###############################################################################

_traffic_quote() {

    printf '%q' "$1"

}

###############################################################################
# _traffic_extract_value
#
# Description:
#   Extract a value from key/value output.
#
# Arguments:
#   $1 = key
#   $2 = text containing key/value pairs
#
# Output:
#   Matching value when found.
###############################################################################

_traffic_extract_value() {

    local KEY="${1:-}"
    local TEXT="${2:-}"

    awk -F= -v search_key="$KEY" '
        $1 == search_key {
            print substr($0, length($1) + 2)
            exit
        }
    ' <<< "$TEXT"

}

###############################################################################
# _traffic_is_integer
#
# Description:
#   Verify that a value is an unsigned integer.
#
# Arguments:
#   $1 = value to validate
#
# Returns:
#   0 when the value is an integer, nonzero otherwise.
###############################################################################

_traffic_is_integer() {

    [[ "${1:-}" =~ ^[0-9]+$ ]]

}

###############################################################################
# _traffic_replay_local_dir
#
# Description:
#   Resolve the local directory used for replay artifacts.
#
# Output:
#   Artifact directory path.
###############################################################################

_traffic_replay_local_dir() {

    if [[ -n "${STATISTICS_DIR:-}" ]]
    then
        printf "%s\n" "$STATISTICS_DIR"
    else
        printf "%s\n" "${REPORTS_DIR}/traffic"
    fi

}

###############################################################################
# _traffic_replay_token
#
# Description:
#   Generate a unique token for replay artifact naming.
#
# Output:
#   Unique token.
###############################################################################

_traffic_replay_token() {

    if [[ -n "${EPOCHREALTIME:-}" ]]
    then
        printf "%s_%s\n" "${EPOCHREALTIME//./_}" "$$"
    else
        printf "%s_%s\n" "$(run_id)" "$$"
    fi

}

###############################################################################
# _traffic_replay_local_output
#
# Description:
#   Build the local replay output artifact path.
#
# Arguments:
#   $1 = replay PCAP path
#
# Output:
#   Local artifact file path.
###############################################################################

_traffic_replay_local_output() {

    local PCAP="$1"
    local OUTPUT_DIR=""
    local BASENAME=""

    OUTPUT_DIR="$(_traffic_replay_local_dir)"
    BASENAME="$(basename "${PCAP%.*}")"

    create_dir "$OUTPUT_DIR"

    printf "%s/%s_%s.tcpreplay.out\n" \
        "$OUTPUT_DIR" \
        "$BASENAME" \
        "$(_traffic_replay_token)"

}

###############################################################################
# _traffic_replay_remote_output
#
# Description:
#   Build the temporary remote replay output path.
#
# Output:
#   Remote artifact file path.
###############################################################################

_traffic_replay_remote_output() {

    printf "/tmp/tcpreplay_%s.out\n" "$(_traffic_replay_token)"

}

###############################################################################
# _traffic_fetch_replay_output
#
# Description:
#   Fetch a replay artifact from the attacker node.
#
# Arguments:
#   $1 = remote artifact path
#   $2 = local artifact path
#
# Output:
#   Replayed command output.
###############################################################################

_traffic_fetch_replay_output() {

    local REMOTE_OUTPUT="$1"
    local LOCAL_OUTPUT="$2"

    if attacker_exec "[ -f '$REMOTE_OUTPUT' ]"
    then
        attacker_get "$REMOTE_OUTPUT" "$LOCAL_OUTPUT" || return $?
        attacker_exec "rm -f '$REMOTE_OUTPUT'" >/dev/null 2>&1 || true

        TRAFFIC_LAST_REPLAY_OUTPUT="$LOCAL_OUTPUT"
        cat "$LOCAL_OUTPUT"
    fi

}

###############################################################################
# _traffic_run_remote_tcpreplay
#
# Description:
#   Execute the structured tcpreplay adapter remotely on attacker.
#
# Arguments:
#   $1 = PCAP path
#   $2 = replay mode
#   $3 = replay rate
#   $4 = local output path
#   $5 = remote output path
#   $@ = optional extra tcpreplay arguments
#
# Returns:
#   Remote replay exit status, or fetch status if artifact retrieval fails.
###############################################################################

_traffic_run_remote_tcpreplay() {

    local PCAP="$1"
    local MODE="$2"
    local RATE="$3"
    local LOCAL_OUTPUT="$4"
    local REMOTE_OUTPUT="$5"
    local INNER_COMMAND=""
    local REMOTE_COMMAND=""
    local REPLAY_STATUS=0
    local FETCH_STATUS=0

    shift 5

    INNER_COMMAND="source $(_traffic_quote "${NETWORK_DIR}/tcpreplay.sh")"
    INNER_COMMAND+=" && tcpreplay_run"
    INNER_COMMAND+=" $(_traffic_quote "${ATTACKER_DATA_IF}")"
    INNER_COMMAND+=" $(_traffic_quote "${PCAP}")"
    INNER_COMMAND+=" $(_traffic_quote "${MODE}")"
    INNER_COMMAND+=" $(_traffic_quote "${RATE}")"

    while (( $# > 0 ))
    do
        INNER_COMMAND+=" $(_traffic_quote "$1")"
        shift
    done

    INNER_COMMAND+=" > $(_traffic_quote "${REMOTE_OUTPUT}") 2>&1"
    REMOTE_COMMAND="bash -lc $(_traffic_quote "${INNER_COMMAND}")"

    attacker_exec "$REMOTE_COMMAND" || REPLAY_STATUS=$?
    _traffic_fetch_replay_output "$REMOTE_OUTPUT" "$LOCAL_OUTPUT" || FETCH_STATUS=$?

    if [[ "$FETCH_STATUS" -ne 0 ]]
    then
        return "$FETCH_STATUS"
    fi

    return "$REPLAY_STATUS"

}

###############################################################################
# _traffic_run_remote_tcpreplay_legacy
#
# Description:
#   Execute the backward-compatible legacy tcpreplay wrapper remotely.
#
# Arguments:
#   $1 = PCAP path
#   $2 = raw option string
#   $3 = local output path
#   $4 = remote output path
#
# Returns:
#   Remote replay exit status, or fetch status if artifact retrieval fails.
###############################################################################

_traffic_run_remote_tcpreplay_legacy() {

    local PCAP="$1"
    local OPTIONS="${2:-}"
    local LOCAL_OUTPUT="$3"
    local REMOTE_OUTPUT="$4"
    local INNER_COMMAND=""
    local REMOTE_COMMAND=""
    local REPLAY_STATUS=0
    local FETCH_STATUS=0
    local TOKENS=()

    tcpreplay_validate_pcap "$PCAP" >/dev/null || return $?

    if [[ -n "$OPTIONS" ]]
    then
        read -r -a TOKENS <<< "$OPTIONS"
    fi

    INNER_COMMAND="source $(_traffic_quote "${NETWORK_DIR}/tcpreplay.sh")"
    INNER_COMMAND+=" && tcpreplay_validate_interface $(_traffic_quote "${ATTACKER_DATA_IF}") >/dev/null"
    INNER_COMMAND+=" && tcpreplay_validate_pcap $(_traffic_quote "${PCAP}") >/dev/null"
    INNER_COMMAND+=' && BINARY="$(tcpreplay_check)"'
    INNER_COMMAND+=" && \"\${BINARY}\" --intf1=$(_traffic_quote "${ATTACKER_DATA_IF}")"

    for TOKEN in "${TOKENS[@]}"
    do
        INNER_COMMAND+=" $(_traffic_quote "${TOKEN}")"
    done

    INNER_COMMAND+=" $(_traffic_quote "${PCAP}")"
    INNER_COMMAND+=" > $(_traffic_quote "${REMOTE_OUTPUT}") 2>&1"
    REMOTE_COMMAND="bash -lc $(_traffic_quote "${INNER_COMMAND}")"

    attacker_exec "$REMOTE_COMMAND" || REPLAY_STATUS=$?
    _traffic_fetch_replay_output "$REMOTE_OUTPUT" "$LOCAL_OUTPUT" || FETCH_STATUS=$?

    if [[ "$FETCH_STATUS" -ne 0 ]]
    then
        return "$FETCH_STATUS"
    fi

    return "$REPLAY_STATUS"

}

###############################################################################
# Public API
###############################################################################

###############################################################################
# traffic_ping
#
# Description:
#   Generate ICMP echo traffic from attacker to target.
#
# Arguments:
#   $1 = target IP or hostname
#   $2 = optional packet count
###############################################################################

traffic_ping() {

    local TARGET="$1"
    local COUNT="${2:-$PING_COUNT}"

    attacker_exec "ping -c ${COUNT} ${TARGET}"

}

###############################################################################
# traffic_ping_flood
#
# Description:
#   Generate ICMP flood traffic from attacker to target.
#
# Arguments:
#   $1 = target IP or hostname
#   $2 = optional packet count
###############################################################################

traffic_ping_flood() {

    local TARGET="$1"
    local COUNT="${2:-1000}"

    attacker_exec "ping -f -c ${COUNT} ${TARGET}"

}

###############################################################################
# traffic_arp
#
# Description:
#   Generate ARP traffic from attacker to target.
#
# Arguments:
#   $1 = target IP or hostname
#   $2 = optional packet count
###############################################################################

traffic_arp() {

    local TARGET="$1"
    local COUNT="${2:-5}"

    attacker_exec "arping -c ${COUNT} ${TARGET}"

}

###############################################################################
# traffic_tcp
#
# Description:
#   Perform a basic TCP connectivity check from attacker.
#
# Arguments:
#   $1 = target IP or hostname
#   $2 = target port
###############################################################################

traffic_tcp() {

    local TARGET="$1"
    local PORT="$2"

    attacker_exec "timeout 5 bash -c '</dev/tcp/${TARGET}/${PORT}'"

}

###############################################################################
# traffic_udp
#
# Description:
#   Perform a basic UDP connectivity check from attacker.
#
# Arguments:
#   $1 = target IP or hostname
#   $2 = target port
###############################################################################

traffic_udp() {

    local TARGET="$1"
    local PORT="$2"

    attacker_exec "echo test | nc -u -w2 ${TARGET} ${PORT}"

}

###############################################################################
# Compatibility Layer
###############################################################################

###############################################################################
# traffic_tcpreplay
#
# Description:
#   Backward-compatible wrapper for raw tcpreplay option strings.
#
# Arguments:
#   $1 = PCAP path
#   $2 = raw tcpreplay option string
###############################################################################

traffic_tcpreplay() {

    local PCAP="$1"
    local OPTIONS="${2:-}"
    local LOCAL_OUTPUT=""
    local REMOTE_OUTPUT=""

    [[ -n "$PCAP" ]] || abort "No PCAP file specified."

    LOCAL_OUTPUT="$(_traffic_replay_local_output "$PCAP")"
    REMOTE_OUTPUT="$(_traffic_replay_remote_output)"

    _traffic_run_remote_tcpreplay_legacy \
        "$PCAP" \
        "$OPTIONS" \
        "$LOCAL_OUTPUT" \
        "$REMOTE_OUTPUT"

}

###############################################################################
# traffic_replay
#
# Description:
#   Replay traffic using the configured framework replay settings.
#
# Arguments:
#   $1 = optional PCAP path override
###############################################################################

traffic_replay() {

    local PCAP="${1:-$DEFAULT_PCAP}"

    [[ -n "$PCAP" ]] || abort "No PCAP file specified."

    case "$REPLAY_TOOL" in
        tcpreplay)
            traffic_replay_pps "$PCAP" "${REPLAY_RATE_PPS}"
            ;;
        *)
            abort "Unsupported replay tool: ${REPLAY_TOOL}"
            ;;
    esac

}

###############################################################################
# traffic_replay_pps
#
# Description:
#   Replay traffic using packets-per-second mode.
#
# Arguments:
#   $1 = PCAP path
#   $2 = packets-per-second rate
###############################################################################

traffic_replay_pps() {

    local PCAP="$1"
    local PPS="$2"
    local LOCAL_OUTPUT=""
    local REMOTE_OUTPUT=""

    [[ -n "$PCAP" ]] || abort "No PCAP file specified."
    [[ -n "$PPS" ]] || abort "No PPS rate specified."

    tcpreplay_validate_pcap "$PCAP" >/dev/null || return $?

    LOCAL_OUTPUT="$(_traffic_replay_local_output "$PCAP")"
    REMOTE_OUTPUT="$(_traffic_replay_remote_output)"

    _traffic_run_remote_tcpreplay \
        "$PCAP" \
        "pps" \
        "$PPS" \
        "$LOCAL_OUTPUT" \
        "$REMOTE_OUTPUT"

}

###############################################################################
# traffic_replay_mbps
#
# Description:
#   Replay traffic using megabits-per-second mode.
#
# Arguments:
#   $1 = PCAP path
#   $2 = Mbps rate
###############################################################################

traffic_replay_mbps() {

    local PCAP="$1"
    local MBPS="$2"
    local LOCAL_OUTPUT=""
    local REMOTE_OUTPUT=""

    [[ -n "$PCAP" ]] || abort "No PCAP file specified."
    [[ -n "$MBPS" ]] || abort "No Mbps rate specified."

    tcpreplay_validate_pcap "$PCAP" >/dev/null || return $?

    LOCAL_OUTPUT="$(_traffic_replay_local_output "$PCAP")"
    REMOTE_OUTPUT="$(_traffic_replay_remote_output)"

    _traffic_run_remote_tcpreplay \
        "$PCAP" \
        "mbps" \
        "$MBPS" \
        "$LOCAL_OUTPUT" \
        "$REMOTE_OUTPUT"

}

###############################################################################
# traffic_replay_loop
#
# Description:
#   Replay traffic with a loop count using the legacy wrapper.
#
# Arguments:
#   $1 = PCAP path
#   $2 = loop count
###############################################################################

traffic_replay_loop() {

    local PCAP="$1"
    local LOOP="$2"

    traffic_tcpreplay "$PCAP" "--loop=${LOOP}"

}

###############################################################################
# traffic_replay_statistics
#
# Description:
#   Return structured replay statistics for a replay artifact.
#
# Arguments:
#   $1 = optional replay output artifact path
#
# Output:
#   Key/value replay statistics parsed by tcpreplay services.
###############################################################################

traffic_replay_statistics() {

    local OUTPUT_FILE="${1:-${TRAFFIC_LAST_REPLAY_OUTPUT:-}}"

    [[ -n "$OUTPUT_FILE" ]] || {
        abort "No replay output artifact available."
        return 1
    }

    tcpreplay_statistics "$OUTPUT_FILE"

}

###############################################################################
# traffic_replay_verify
#
# Description:
#   Verify replay success using replay statistics only.
#
# Arguments:
#   $1 = optional replay output artifact path
#
# Output:
#   Key/value replay verification summary.
#
# Returns:
#   0 when replay verification passes, 1 when it fails, or a propagated
#   parser/validation error from underlying replay services.
###############################################################################

traffic_replay_verify() {

    local OUTPUT_FILE="${1:-${TRAFFIC_LAST_REPLAY_OUTPUT:-}}"
    local STATS=""
    local PACKETS_SENT=""
    local SUCCESSFUL_PACKETS=""
    local FAILED_PACKETS=""
    local RESULT="${_TRAFFIC_FAIL}"

    STATS="$(traffic_replay_statistics "$OUTPUT_FILE")" || return $?

    PACKETS_SENT="$(_traffic_extract_value packets_sent "$STATS")"
    SUCCESSFUL_PACKETS="$(_traffic_extract_value successful_packets "$STATS")"
    FAILED_PACKETS="$(_traffic_extract_value failed_packets "$STATS")"

    _traffic_is_integer "$PACKETS_SENT" || return 1
    _traffic_is_integer "$SUCCESSFUL_PACKETS" || return 1
    _traffic_is_integer "$FAILED_PACKETS" || return 1

    if (( PACKETS_SENT > 0 )) \
        && (( FAILED_PACKETS == 0 )) \
        && (( SUCCESSFUL_PACKETS == PACKETS_SENT ))
    then
        RESULT="${_TRAFFIC_PASS}"
    fi

    printf "output_file=%s\n" "$OUTPUT_FILE"
    printf "packets_sent=%s\n" "$PACKETS_SENT"
    printf "successful_packets=%s\n" "$SUCCESSFUL_PACKETS"
    printf "failed_packets=%s\n" "$FAILED_PACKETS"
    printf "result=%s\n" "$RESULT"

    [[ "$RESULT" == "${_TRAFFIC_PASS}" ]]

}

###############################################################################
# traffic_stop
#
# Description:
#   Stop replay or ping traffic on attacker.
###############################################################################

traffic_stop() {

    attacker_exec "pkill -x tcpreplay >/dev/null 2>&1 || true"
    attacker_exec "pkill -x ping >/dev/null 2>&1 || true"

}

###############################################################################
# traffic_wait
#
# Description:
#   Wait until remote replay completes on attacker.
###############################################################################

traffic_wait() {

    while attacker_exec "pgrep -x tcpreplay >/dev/null"
    do
        sleep 1
    done

}

###############################################################################
# traffic_check_pcap
#
# Description:
#   Verify that the replay PCAP exists on attacker.
#
# Arguments:
#   $1 = PCAP path
###############################################################################

traffic_check_pcap() {

    local PCAP="$1"

    attacker_exec "[ -f '${PCAP}' ]"

}

###############################################################################
# traffic_summary
#
# Description:
#   Print a short summary of replay configuration.
###############################################################################

traffic_summary() {

cat <<EOF2

============================================================
Traffic Generator
============================================================

Replay Tool : ${REPLAY_TOOL}
Replay Rate : ${REPLAY_RATE_PPS} pps
Interface   : ${ATTACKER_DATA_IF}
Target      : ${TARGET_DATA_IP}

============================================================

EOF2

}

###############################################################################
# End of Library
###############################################################################
