#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# Module      : tcpreplay.sh
# Description : tcpreplay abstraction layer.
#
# Responsibilities
#   - Verify tcpreplay installation
#   - Validate replay interfaces
#   - Validate PCAP files
#   - Retrieve PCAP information
#   - Build tcpreplay replay options
#   - Execute traffic replay
#   - Parse tcpreplay statistics
#   - Verify replay execution
#
# Design Rules
#   - No source statements
#   - No logging
#   - No reporting
#   - No exit calls
#   - No external library dependencies
#   - Return status via return code
#   - Return data via stdout
#
###############################################################################

[[ -n "${TCPREPLAY_LOADED:-}" ]] && return
TCPREPLAY_LOADED=1

###############################################################################
# Internal Defaults
###############################################################################

readonly _TCPREPLAY_SUCCESS="${SUCCESS:-0}"
readonly _TCPREPLAY_ERR_GENERAL="${ERR_GENERAL:-1}"
readonly _TCPREPLAY_ERR_INVALID_ARGUMENT="${ERR_INVALID_ARGUMENT:-2}"
readonly _TCPREPLAY_ERR_COMMAND_NOT_FOUND="${ERR_COMMAND_NOT_FOUND:-3}"
readonly _TCPREPLAY_ERR_FILE_NOT_FOUND="${ERR_FILE_NOT_FOUND:-4}"
readonly _TCPREPLAY_ERR_FILE_NOT_READABLE="${ERR_FILE_NOT_READABLE:-5}"
readonly _TCPREPLAY_ERR_INVALID_PCAP="${ERR_INVALID_PCAP:-6}"
readonly _TCPREPLAY_ERR_INTERFACE_NOT_FOUND="${ERR_INTERFACE_NOT_FOUND:-7}"
readonly _TCPREPLAY_ERR_INTERFACE_DOWN="${ERR_INTERFACE_DOWN:-8}"
readonly _TCPREPLAY_FAILURE="${FAILURE:-1}"

readonly _TCPREPLAY_PASS="${PASS:-PASS}"
readonly _TCPREPLAY_FAIL="${FAIL:-FAIL}"

readonly _TCPREPLAY_CMD="${CMD_TCPREPLAY:-tcpreplay}"
readonly _TCPREPLAY_CAPINFOS_CMD="${CMD_CAPINFOS:-capinfos}"
readonly _TCPREPLAY_IP_CMD="${CMD_IP:-ip}"

readonly _TCPREPLAY_MODE_PPS="${REPLAY_MODE_PPS:-pps}"
readonly _TCPREPLAY_MODE_MBPS="${REPLAY_MODE_MBPS:-mbps}"
readonly _TCPREPLAY_MODE_TOPSPEED="${REPLAY_MODE_TOPSPEED:-topspeed}"
readonly _TCPREPLAY_MODE_MULTIPLIER="${REPLAY_MODE_MULTIPLIER:-multiplier}"

###############################################################################
# Public API
###############################################################################
#
# tcpreplay_check
# tcpreplay_version
# tcpreplay_validate_interface
# tcpreplay_validate_pcap
# tcpreplay_pcap_info
# tcpreplay_run
# tcpreplay_statistics
# tcpreplay_verify
#
###############################################################################

###############################################################################
# Internal Helpers
###############################################################################

_tcpreplay_is_number()
{
    [[ "${1:-}" =~ ^[0-9]+([.][0-9]+)?$ ]]
}

_tcpreplay_is_integer()
{
    [[ "${1:-}" =~ ^[0-9]+$ ]]
}

_tcpreplay_absolute_path()
{
    local path="${1:-}"

    [[ -n "$path" ]] || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    if command -v realpath >/dev/null 2>&1; then
        realpath "$path"
        return $?
    fi

    if command -v readlink >/dev/null 2>&1; then
        readlink -f "$path"
        return $?
    fi

    (
        cd "$(dirname "$path")" >/dev/null 2>&1 || exit 1
        printf "%s/%s\n" "$PWD" "$(basename "$path")"
    )
}

_tcpreplay_build_rate_option()
{
    local mode="${1:-}"
    local rate="${2:-}"

    case "$mode" in
        "$_TCPREPLAY_MODE_PPS")
            _tcpreplay_is_number "$rate" \
                || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
            printf "%s\n" "--pps=${rate}"
            ;;

        "$_TCPREPLAY_MODE_MBPS")
            _tcpreplay_is_number "$rate" \
                || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
            printf "%s\n" "--mbps=${rate}"
            ;;

        "$_TCPREPLAY_MODE_MULTIPLIER")
            _tcpreplay_is_number "$rate" \
                || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
            printf "%s\n" "--multiplier=${rate}"
            ;;

        "$_TCPREPLAY_MODE_TOPSPEED")
            if [[ -n "$rate" && "$rate" != "-" ]]; then
                return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
            fi
            printf "%s\n" "--topspeed"
            ;;

        *)
            return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
            ;;
    esac

    return "$_TCPREPLAY_SUCCESS"
}

_tcpreplay_extract_value()
{
    local key="${1:-}"
    local text="${2:-}"

    awk -F= -v search_key="$key" '
        $1 == search_key {
            print substr($0, length($1) + 2)
            exit
        }
    ' <<< "$text"
}

_tcpreplay_validate_interface_with_ip()
{
    local interface="${1:-}"
    local ip_output=""

    command -v "$_TCPREPLAY_IP_CMD" >/dev/null 2>&1 \
        || return "$_TCPREPLAY_ERR_INTERFACE_NOT_FOUND"

    ip_output="$("$_TCPREPLAY_IP_CMD" link show dev "$interface" 2>/dev/null)" \
        || return "$_TCPREPLAY_ERR_INTERFACE_NOT_FOUND"

    [[ -n "$ip_output" ]] || return "$_TCPREPLAY_ERR_INTERFACE_NOT_FOUND"

    if grep -q 'state DOWN' <<< "$ip_output"; then
        return "$_TCPREPLAY_ERR_INTERFACE_DOWN"
    fi

    printf "%s\n" "$interface"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_check
#
# Description:
#   Verify that required replay tools are installed.
#
# Arguments:
#   None
#
# Output:
#   Absolute path to tcpreplay binary.
#
# Returns:
#   SUCCESS
#   ERR_COMMAND_NOT_FOUND
###############################################################################

tcpreplay_check()
{
    local binary=""

    binary="$(command -v "$_TCPREPLAY_CMD" 2>/dev/null)" \
        || return "$_TCPREPLAY_ERR_COMMAND_NOT_FOUND"

    [[ -x "$binary" ]] \
        || return "$_TCPREPLAY_ERR_COMMAND_NOT_FOUND"

    command -v "$_TCPREPLAY_CAPINFOS_CMD" >/dev/null 2>&1 \
        || return "$_TCPREPLAY_ERR_COMMAND_NOT_FOUND"

    printf "%s\n" "$binary"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_version
#
# Description:
#   Return installed tcpreplay version.
#
# Arguments:
#   None
#
# Output:
#   Version string.
#
# Returns:
#   SUCCESS
#   ERR_COMMAND_NOT_FOUND
#   ERR_GENERAL
###############################################################################

tcpreplay_version()
{
    local binary=""
    local version=""

    binary="$(tcpreplay_check)" \
        || return "$_TCPREPLAY_ERR_COMMAND_NOT_FOUND"

    version="$(
        "$binary" --version 2>/dev/null |
        awk 'NR == 1 { print $3 }'
    )"

    [[ -n "$version" ]] \
        || return "$_TCPREPLAY_ERR_GENERAL"

    printf "%s\n" "$version"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_validate_interface
#
# Description:
#   Validate replay network interface.
#
# Arguments:
#   $1 = interface name
#
# Output:
#   Interface name.
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_INTERFACE_NOT_FOUND
#   ERR_INTERFACE_DOWN
###############################################################################

tcpreplay_validate_interface()
{
    local interface="${1:-}"
    local state=""

    [[ -n "$interface" ]] \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    if [[ -d "/sys/class/net/$interface" && -r "/sys/class/net/$interface/operstate" ]]; then
        state="$(<"/sys/class/net/$interface/operstate")"

        [[ "$state" == "up" || "$state" == "unknown" ]] \
            || return "$_TCPREPLAY_ERR_INTERFACE_DOWN"

        printf "%s\n" "$interface"

        return "$_TCPREPLAY_SUCCESS"
    fi

    _tcpreplay_validate_interface_with_ip "$interface"
}

###############################################################################
# tcpreplay_validate_pcap
#
# Description:
#   Validate PCAP file before replay.
#
# Arguments:
#   $1 = PCAP file.
#
# Output:
#   Absolute PCAP path.
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_FILE_NOT_FOUND
#   ERR_FILE_NOT_READABLE
#   ERR_INVALID_PCAP
###############################################################################

tcpreplay_validate_pcap()
{
    local pcap="${1:-}"
    local absolute_path=""

    [[ -n "$pcap" ]] \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    [[ -f "$pcap" ]] \
        || return "$_TCPREPLAY_ERR_FILE_NOT_FOUND"

    [[ -r "$pcap" ]] \
        || return "$_TCPREPLAY_ERR_FILE_NOT_READABLE"

    [[ -s "$pcap" ]] \
        || return "$_TCPREPLAY_ERR_INVALID_PCAP"

    "$_TCPREPLAY_CAPINFOS_CMD" "$pcap" >/dev/null 2>&1 \
        || return "$_TCPREPLAY_ERR_INVALID_PCAP"

    absolute_path="$(_tcpreplay_absolute_path "$pcap")" \
        || return "$_TCPREPLAY_ERR_GENERAL"

    [[ -n "$absolute_path" ]] \
        || return "$_TCPREPLAY_ERR_GENERAL"

    printf "%s\n" "$absolute_path"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_pcap_info
#
# Description:
#   Return selected metadata for a validated PCAP file.
#
# Arguments:
#   $1 = PCAP file.
#
# Output:
#   Key/value pairs:
#     pcap_path
#     packet_count
#     file_size
#     capture_duration
#     first_packet_time
#     last_packet_time
#     sha256
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_FILE_NOT_FOUND
#   ERR_FILE_NOT_READABLE
#   ERR_INVALID_PCAP
#   ERR_GENERAL
###############################################################################

tcpreplay_pcap_info()
{
    local pcap=""
    local capinfos_output=""
    local info=""

    pcap="$(tcpreplay_validate_pcap "${1:-}")" || return $?
    capinfos_output="$("$_TCPREPLAY_CAPINFOS_CMD" "$pcap")" \
        || return "$_TCPREPLAY_ERR_INVALID_PCAP"

    info="$(
        awk -F': +' -v pcap_path="$pcap" '
            BEGIN {
                packet_count = ""
                file_size = ""
                capture_duration = ""
                first_packet_time = ""
                last_packet_time = ""
                sha256 = ""
            }
            $1 == "Number of packets" { packet_count = $2 }
            $1 == "File size" { file_size = $2 }
            $1 == "Capture duration" { capture_duration = $2 }
            $1 == "First packet time" { first_packet_time = $2 }
            $1 == "Last packet time" { last_packet_time = $2 }
            $1 == "SHA256" { sha256 = $2 }
            END {
                printf "pcap_path=%s\n", pcap_path
                printf "packet_count=%s\n", packet_count
                printf "file_size=%s\n", file_size
                printf "capture_duration=%s\n", capture_duration
                printf "first_packet_time=%s\n", first_packet_time
                printf "last_packet_time=%s\n", last_packet_time
                printf "sha256=%s\n", sha256
            }
        ' <<< "$capinfos_output"
    )"

    [[ -n "$(_tcpreplay_extract_value packet_count "$info")" ]] \
        || return "$_TCPREPLAY_ERR_GENERAL"

    printf "%s\n" "$info"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_run
#
# Description:
#   Execute tcpreplay against a validated interface and PCAP file.
#
# Arguments:
#   $1 = interface name
#   $2 = PCAP file
#   $3 = replay mode (pps|mbps|topspeed|multiplier)
#   $4 = replay rate (required for pps, mbps, multiplier; use "" for topspeed)
#   $5... = optional extra tcpreplay arguments, each as a separate parameter
#
# Output:
#   Raw tcpreplay stdout/stderr emitted by the tcpreplay process.
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_COMMAND_NOT_FOUND
#   ERR_FILE_NOT_FOUND
#   ERR_FILE_NOT_READABLE
#   ERR_INVALID_PCAP
#   ERR_INTERFACE_NOT_FOUND
#   ERR_INTERFACE_DOWN
#   ERR_GENERAL
###############################################################################

tcpreplay_run()
{
    local interface=""
    local pcap=""
    local mode="${3:-}"
    local rate="${4:-}"
    local binary=""
    local rate_option=""
    local command=()

    interface="$(tcpreplay_validate_interface "${1:-}")" || return $?
    pcap="$(tcpreplay_validate_pcap "${2:-}")" || return $?

    binary="$(tcpreplay_check)" || return $?
    rate_option="$(_tcpreplay_build_rate_option "$mode" "$rate")" || return $?

    command=("$binary" "--intf1=${interface}" "$rate_option")

    shift 4 || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    while (( $# > 0 ))
    do
        command+=("$1")
        shift
    done

    command+=("$pcap")

    "${command[@]}"
}

###############################################################################
# tcpreplay_statistics
#
# Description:
#   Parse tcpreplay output captured in a file.
#
# Arguments:
#   $1 = file containing tcpreplay output
#
# Output:
#   Key/value pairs:
#     interface
#     packets_sent
#     bytes_sent
#     duration_seconds
#     rated_bps
#     rated_mbps
#     rated_pps
#     flows
#     flow_packets
#     non_flow_packets
#     successful_packets
#     failed_packets
#     truncated_packets
#     retried_enobufs
#     retried_eagain
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_FILE_NOT_FOUND
#   ERR_FILE_NOT_READABLE
#   ERR_GENERAL
###############################################################################

tcpreplay_statistics()
{
    local output_file="${1:-}"
    local line=""
    local stripped_line=""

    local interface=""
    local packets_sent=""
    local bytes_sent=""
    local duration_seconds=""
    local rated_bps=""
    local rated_mbps=""
    local rated_pps=""
    local flows=""
    local flow_packets=""
    local non_flow_packets=""
    local successful_packets=""
    local failed_packets=""
    local truncated_packets=""
    local retried_enobufs=""
    local retried_eagain=""

    [[ -n "$output_file" ]]         || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    [[ -f "$output_file" ]]         || return "$_TCPREPLAY_ERR_FILE_NOT_FOUND"

    [[ -r "$output_file" ]]         || return "$_TCPREPLAY_ERR_FILE_NOT_READABLE"

    while IFS= read -r line || [[ -n "$line" ]]
    do
        stripped_line="${line#"${line%%[![:space:]]*}"}"

        case "$stripped_line" in
            Actual:*)
                if [[ "$stripped_line" =~ ^Actual:[[:space:]]*([0-9][0-9,]*)[[:space:]]+packets[[:space:]]+\(([0-9][0-9,]*)[[:space:]]+bytes\)[[:space:]]+sent[[:space:]]+in[[:space:]]+([0-9]+([.][0-9]+)?)[[:space:]]+seconds ]]; then
                    packets_sent="${BASH_REMATCH[1]//,/}"
                    bytes_sent="${BASH_REMATCH[2]//,/}"
                    duration_seconds="${BASH_REMATCH[3]}"
                fi
                ;;

            Rated:*)
                if [[ "$stripped_line" =~ ^Rated:[[:space:]]*([0-9][0-9.,]*)[[:space:]]+[bB]ps,[[:space:]]*([0-9][0-9.,]*)[[:space:]]+Mbps,[[:space:]]*([0-9][0-9.,]*)[[:space:]]+pps ]]; then
                    rated_bps="${BASH_REMATCH[1]//,/}"
                    rated_mbps="${BASH_REMATCH[2]//,/}"
                    rated_pps="${BASH_REMATCH[3]//,/}"
                fi
                ;;

            Flows:*)
                if [[ "$stripped_line" =~ ^Flows:[[:space:]]*([0-9][0-9,]*)[[:space:]]+flows ]]; then
                    flows="${BASH_REMATCH[1]//,/}"
                fi

                if [[ "$stripped_line" =~ ([0-9][0-9,]*)[[:space:]]+flow[[:space:]]+packets ]]; then
                    flow_packets="${BASH_REMATCH[1]//,/}"
                fi

                if [[ "$stripped_line" =~ ([0-9][0-9,]*)[[:space:]]+(unique[[:space:]]+)?non-flow[[:space:]]+packets ]]; then
                    non_flow_packets="${BASH_REMATCH[1]//,/}"
                fi
                ;;

            Statistics\ for\ network\ device:*)
                if [[ "$stripped_line" =~ ^Statistics[[:space:]]+for[[:space:]]+network[[:space:]]+device:[[:space:]]*(.+)$ ]]; then
                    interface="${BASH_REMATCH[1]}"
                fi
                ;;

            Successful\ packets:*)
                if [[ "$stripped_line" =~ ^Successful[[:space:]]+packets:[[:space:]]*([0-9][0-9,]*) ]]; then
                    successful_packets="${BASH_REMATCH[1]//,/}"
                fi
                ;;

            Failed\ packets:*)
                if [[ "$stripped_line" =~ ^Failed[[:space:]]+packets:[[:space:]]*([0-9][0-9,]*) ]]; then
                    failed_packets="${BASH_REMATCH[1]//,/}"
                fi
                ;;

            Truncated\ packets:*)
                if [[ "$stripped_line" =~ ^Truncated[[:space:]]+packets:[[:space:]]*([0-9][0-9,]*) ]]; then
                    truncated_packets="${BASH_REMATCH[1]//,/}"
                fi
                ;;

            Retried\ packets\ \(ENOBUFS\):*)
                if [[ "$stripped_line" =~ ^Retried[[:space:]]+packets[[:space:]]+\(ENOBUFS\):[[:space:]]*([0-9][0-9,]*) ]]; then
                    retried_enobufs="${BASH_REMATCH[1]//,/}"
                fi
                ;;

            Retried\ packets\ \(EAGAIN\):*)
                if [[ "$stripped_line" =~ ^Retried[[:space:]]+packets[[:space:]]+\(EAGAIN\):[[:space:]]*([0-9][0-9,]*) ]]; then
                    retried_eagain="${BASH_REMATCH[1]//,/}"
                fi
                ;;
        esac
    done < "$output_file"

    [[ -n "$packets_sent" ]]         || return "$_TCPREPLAY_ERR_GENERAL"

    printf "interface=%s
" "$interface"
    printf "packets_sent=%s
" "$packets_sent"
    printf "bytes_sent=%s
" "$bytes_sent"
    printf "duration_seconds=%s
" "$duration_seconds"
    printf "rated_bps=%s
" "$rated_bps"
    printf "rated_mbps=%s
" "$rated_mbps"
    printf "rated_pps=%s
" "$rated_pps"
    printf "flows=%s
" "$flows"
    printf "flow_packets=%s
" "$flow_packets"
    printf "non_flow_packets=%s
" "$non_flow_packets"
    printf "successful_packets=%s
" "$successful_packets"
    printf "failed_packets=%s
" "$failed_packets"
    printf "truncated_packets=%s
" "$truncated_packets"
    printf "retried_enobufs=%s
" "$retried_enobufs"
    printf "retried_eagain=%s
" "$retried_eagain"

    return "$_TCPREPLAY_SUCCESS"
}

###############################################################################
# tcpreplay_verify
#
# Description:
#   Compare expected, sent, and captured packet counts.
#
# Arguments:
#   $1 = expected packet count
#   $2 = sent packet count
#   $3 = captured packet count
#   $4 = optional tolerance (default: 0)
#
# Output:
#   Key/value pairs:
#     expected_packets
#     sent_packets
#     captured_packets
#     sent_difference
#     capture_difference
#     tolerance
#     result
#
# Returns:
#   SUCCESS when all differences are within tolerance
#   FAILURE when any difference exceeds tolerance
#   ERR_INVALID_ARGUMENT for invalid inputs
###############################################################################

tcpreplay_verify()
{
    local expected_packets="${1:-}"
    local sent_packets="${2:-}"
    local captured_packets="${3:-}"
    local tolerance="${4:-0}"

    local sent_difference=0
    local capture_difference=0
    local result="$_TCPREPLAY_PASS"

    _tcpreplay_is_integer "$expected_packets" \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
    _tcpreplay_is_integer "$sent_packets" \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
    _tcpreplay_is_integer "$captured_packets" \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"
    _tcpreplay_is_integer "$tolerance" \
        || return "$_TCPREPLAY_ERR_INVALID_ARGUMENT"

    sent_difference=$(( expected_packets - sent_packets ))
    capture_difference=$(( sent_packets - captured_packets ))

    (( sent_difference < 0 )) && sent_difference=$(( -sent_difference ))
    (( capture_difference < 0 )) && capture_difference=$(( -capture_difference ))

    if (( sent_difference > tolerance || capture_difference > tolerance )); then
        result="$_TCPREPLAY_FAIL"
    fi

    printf "expected_packets=%s\n" "$expected_packets"
    printf "sent_packets=%s\n" "$sent_packets"
    printf "captured_packets=%s\n" "$captured_packets"
    printf "sent_difference=%s\n" "$sent_difference"
    printf "capture_difference=%s\n" "$capture_difference"
    printf "tolerance=%s\n" "$tolerance"
    printf "result=%s\n" "$result"

    [[ "$result" == "$_TCPREPLAY_PASS" ]] \
        && return "$_TCPREPLAY_SUCCESS"

    return "$_TCPREPLAY_FAILURE"
}

###############################################################################
# End of Library
###############################################################################
