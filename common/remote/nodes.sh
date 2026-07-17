#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Node Abstraction Layer
# ============================================================


###############################################################
# Generic Dispatcher
###############################################################

node_ip() {

    case "$1" in
        attacker) echo "$ATTACKER_MGMT_IP" ;;
        target)   echo "$TARGET_MGMT_IP" ;;
        ids)      echo "$IDS_MGMT_IP" ;;
        ovs)      echo "$OVS_MGMT_IP" ;;
        *)
            abort "Unknown node: $1"
            ;;
    esac

}

is_local_node() {

    local NODE="$1"

    local NODE_IP
    NODE_IP="$(node_ip "$NODE")"

    ip addr show | grep -qw "$NODE_IP"

}

###############################################################
# Generic Execute
###############################################################

node_exec() {

    local NODE="$1"
    shift

    if is_local_node "$NODE"; then
        bash -c "$*"
    else
        ssh_exec "$(node_ip "$NODE")" "$@"
    fi

}

node_exec_bg() {

    local NODE="$1"
    shift

    if is_local_node "$NODE"; then
        bash -c "$*" &
    else
        ssh_exec_bg ...
    fi

}

###############################################################
# Generic SCP
###############################################################

node_get() {

    local NODE="$1"
    local REMOTE="$2"
    local LOCAL="$3"

    if is_local_node "$NODE"; then
        cp "$REMOTE" "$LOCAL"
    else
        scp_get "$(node_ip "$NODE")" "$REMOTE" "$LOCAL"
    fi

}

node_put() {

    local NODE="$1"
    local LOCAL="$2"
    local REMOTE="$3"

    if is_local_node "$NODE"; then
        cp "$LOCAL" "$REMOTE"
    else
        scp_put "$LOCAL" "$(node_ip "$NODE")" "$REMOTE"
    fi

}

###############################################################
# Convenience Wrappers
###############################################################

attacker_exec() { node_exec attacker "$@"; }
target_exec()   { node_exec target "$@"; }
ids_exec()      { node_exec ids "$@"; }
ovs_exec()      { node_exec ovs "$@"; }

attacker_exec_bg() { node_exec_bg attacker "$@"; }
target_exec_bg()   { node_exec_bg target "$@"; }
ids_exec_bg()      { node_exec_bg ids "$@"; }
ovs_exec_bg()      { node_exec_bg ovs "$@"; }

attacker_get() { node_get attacker "$@"; }
target_get()   { node_get target "$@"; }
ids_get()      { node_get ids "$@"; }
ovs_get()      { node_get ovs "$@"; }

attacker_put() { node_put attacker "$@"; }
target_put()   { node_put target "$@"; }
ids_put()      { node_put ids "$@"; }
ovs_put()      { node_put ovs "$@"; }

###############################################################
# Validation
###############################################################

check_node() {

    local NODE="$1"

    if is_local_node "$NODE"; then
        return 0
    fi

    ssh_available "$(node_ip "$NODE")"

}

check_all_nodes() {

    local FAILED=0

    print_header "Checking Remote Nodes"

    for NODE in attacker target ids ovs
    do

        if check_node "$NODE"
        then
            log_success "$NODE"
        else
            log_error "$NODE"
            FAILED=1
        fi

    done

    return "$FAILED"

}

###############################################################
# Information
###############################################################

node_hostname() {

    local NODE="$1"

    node_exec "$NODE" hostname

}

node_uptime() {

    local NODE="$1"

    node_exec "$NODE" uptime

}

node_kernel() {

    local NODE="$1"

    node_exec "$NODE" "uname -r"

}

###############################################################
# Broadcast
###############################################################

node_exec_all() {

    local CMD="$*"

    attacker_exec "$CMD"
    target_exec "$CMD"
    ids_exec "$CMD"
    ovs_exec "$CMD"

}