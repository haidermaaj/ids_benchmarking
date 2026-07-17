#!/usr/bin/env bash

###############################################################
#
# IDS Benchmark Framework
#
# Network Measurement Module
#
###############################################################

###############################################################
# Generic Ping
###############################################################

network_ping() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    node_exec "$NODE" "ping -c ${COUNT} ${TARGET}"

}

###############################################################
# Reachability
###############################################################

network_is_reachable() {

    local NODE="$1"
    local TARGET="$2"

    network_ping "$NODE" "$TARGET" 2 >/dev/null 2>&1

}

###############################################################
# Wait Until Reachable
###############################################################

network_wait() {

    local NODE="$1"
    local TARGET="$2"

    local RETRIES=30

    while (( RETRIES > 0 ))
    do

        if network_is_reachable "$NODE" "$TARGET"
        then
            return 0
        fi

        sleep 2
        ((RETRIES--))

    done

    return 1

}

###############################################################
# Packet Loss (%)
###############################################################

network_packet_loss() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    network_ping "$NODE" "$TARGET" "$COUNT" |
    awk -F',' '
        /packet loss/ {
            gsub(/^[ \t]+|[ \t]+$/, "", $3)
            sub(/%.*/, "", $3)
            print $3
        }
    '

}

###############################################################
# RTT Statistics
###############################################################

network_rtt_min() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    network_ping "$NODE" "$TARGET" "$COUNT" |
        awk -F'=' '/min\/avg\/max/ {
            split($2, a, "/")
            print a[1]
        }'

}

network_rtt_avg() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    network_ping "$NODE" "$TARGET" "$COUNT" |
        awk -F'=' '/min\/avg\/max/ {
            split($2, a, "/")
            print a[2]
        }'

}

network_rtt_max() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    network_ping "$NODE" "$TARGET" "$COUNT" |
        awk -F'=' '/min\/avg\/max/ {
            split($2, a, "/")
            print a[3]
        }'

}

###############################################################
# Ping Statistics
###############################################################

network_ping_statistics() {

    local NODE="$1"
    local TARGET="$2"
    local COUNT="${3:-$PING_COUNT}"

    local OUTPUT
    OUTPUT="$(network_ping "$NODE" "$TARGET" "$COUNT")" || return 1

    local LOSS="N/A"
    local RTT_MIN="N/A"
    local RTT_AVG="N/A"
    local RTT_MAX="N/A"

    while IFS= read -r line; do

        case "$line" in

            *"packet loss"*)
                LOSS="$(sed -n 's/.* \([0-9.]\+\)% packet loss.*/\1/p' <<< "$line")"
                ;;

            *"min/avg/max"*)
                read -r RTT_MIN RTT_AVG RTT_MAX _ <<< "$(
                    awk -F'=' '
                        {
                            split($2, a, "/")
                            print a[1], a[2], a[3], a[4]
                        }
                    ' <<< "$line"
                )"
                ;;

        esac

    done <<< "$OUTPUT"

    printf "%s %s %s %s\n" \
        "$LOSS" \
        "$RTT_MIN" \
        "$RTT_AVG" \
        "$RTT_MAX"
}

###############################################################
# Network Summary
###############################################################

network_summary() {

    local NODE="$1"
    local TARGET="$2"

    local STATS

    STATS="$(network_ping_statistics "$NODE" "$TARGET")"

    eval "$STATS"

    cat <<EOF

============================================================
Network Summary
============================================================

Source      : ${NODE}
Destination : ${TARGET}

Packet Loss : ${LOSS} %

RTT Min     : ${RTT_MIN} ms
RTT Avg     : ${RTT_AVG} ms
RTT Max     : ${RTT_MAX} ms

============================================================

EOF

}


###############################################################
# Interfaces Status
###############################################################


network_interface_state() {

    local NODE="$1"
    local IFACE="$2"

    node_exec "$NODE" \
        "cat /sys/class/net/${IFACE}/operstate"

}


network_interface_mtu() {

    local NODE="$1"
    local IFACE="$2"

    node_exec "$NODE" \
        "cat /sys/class/net/${IFACE}/mtu"

}


network_interface_speed() {

    local NODE="$1"
    local IFACE="$2"

    node_exec "$NODE" '
        SPEED=$(cat /sys/class/net/'"${IFACE}"'/speed 2>/dev/null || echo Unknown)

        if [ "$SPEED" = "-1" ]; then
            echo "Unknown"
        else
            echo "$SPEED"
        fi
    '
}

network_interface_duplex() {

    local NODE="$1"
    local IFACE="$2"

    node_exec "$NODE" \
        "cat /sys/class/net/${IFACE}/duplex 2>/dev/null || echo Unknown"

}

network_interface_stat() {

    local NODE="$1"
    local IFACE="$2"
    local FIELD="$3"

    node_exec "$NODE" \
        "cat /sys/class/net/${IFACE}/statistics/${FIELD}"

}
