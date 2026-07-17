#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Traffic Generation Module
# ============================================================

source "${CORE_DIR}/utils.sh"
source "${REMOTE_DIR}/nodes.sh"

framework_init

###############################################################
# ICMP Traffic
###############################################################

traffic_ping() {

    local TARGET="$1"
    local COUNT="${2:-$PING_COUNT}"

    attacker_exec "ping -c ${COUNT} ${TARGET}"

}

###############################################################
# ICMP Flood (Root Only)
###############################################################

traffic_ping_flood() {

    local TARGET="$1"
    local COUNT="${2:-1000}"

    attacker_exec "ping -f -c ${COUNT} ${TARGET}"

}

###############################################################
# ARP Traffic
###############################################################

traffic_arp() {

    local TARGET="$1"
    local COUNT="${2:-5}"

    attacker_exec "arping -c ${COUNT} ${TARGET}"

}

###############################################################
# TCP Connectivity Test
###############################################################

traffic_tcp() {

    local TARGET="$1"
    local PORT="$2"

    attacker_exec "timeout 5 bash -c '</dev/tcp/${TARGET}/${PORT}'"

}

###############################################################
# UDP Connectivity Test
###############################################################

traffic_udp() {

    local TARGET="$1"
    local PORT="$2"

    attacker_exec "echo test | nc -u -w2 ${TARGET} ${PORT}"

}

###############################################################
# Generic tcpreplay
###############################################################

traffic_tcpreplay() {

    local PCAP="$1"
    local OPTIONS="$2"

    attacker_exec "
        tcpreplay \
            --intf1=${ATTACKER_DATA_IF} \
            ${OPTIONS} \
            ${PCAP}
    "

}

###############################################################
# Replay Using Framework Settings
###############################################################

traffic_replay() {

    local PCAP="${1:-$DEFAULT_PCAP}"

    [[ -n "$PCAP" ]] || abort "No PCAP file specified."

    case "$REPLAY_TOOL" in

        tcpreplay)

            traffic_tcpreplay \
                "$PCAP" \
                "--pps=${REPLAY_RATE_PPS}"

            ;;

        *)

            abort "Unsupported replay tool: ${REPLAY_TOOL}"

            ;;

    esac

}

###############################################################
# Replay Modes
###############################################################

traffic_replay_pps() {

    local PCAP="$1"
    local PPS="$2"

    traffic_tcpreplay \
        "$PCAP" \
        "--pps=${PPS}"

}

traffic_replay_mbps() {

    local PCAP="$1"
    local MBPS="$2"

    traffic_tcpreplay \
        "$PCAP" \
        "--mbps=${MBPS}"

}

traffic_replay_loop() {

    local PCAP="$1"
    local LOOP="$2"

    traffic_tcpreplay \
        "$PCAP" \
        "--loop=${LOOP}"

}

###############################################################
# Stop Traffic
###############################################################

traffic_stop() {

    attacker_exec "pkill -f tcpreplay >/dev/null 2>&1 || true"

    attacker_exec "pkill -f ping >/dev/null 2>&1 || true"

}

###############################################################
# Wait Until Replay Finishes
###############################################################

traffic_wait() {

    while attacker_exec "pgrep -x tcpreplay >/dev/null"
    do
        sleep 1
    done

}

###############################################################
# Validate PCAP
###############################################################

traffic_check_pcap() {

    local PCAP="$1"

    attacker_exec "[ -f '${PCAP}' ]"

}

###############################################################
# Summary
###############################################################

traffic_summary() {

cat <<EOF

============================================================
Traffic Generator
============================================================

Replay Tool : ${REPLAY_TOOL}

Replay Rate : ${REPLAY_RATE_PPS} pps

Interface   : ${ATTACKER_DATA_IF}

Target      : ${TARGET_DATA_IP}

============================================================

EOF

}