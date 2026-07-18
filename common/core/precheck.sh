#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Environment Precheck Module
# ============================================================

source "${CORE_DIR}/utils.sh"
source "${CORE_DIR}/assert.sh"
source "${REMOTE_DIR}/ssh.sh"
source "${REMOTE_DIR}/nodes.sh"
source "${NETWORK_DIR}/tcpreplay.sh"

###############################################################
# Required Commands
###############################################################

REQUIRED_COMMANDS=(
    ssh
    scp
    ping
    tcpdump
    tshark
    capinfos
    editcap
)

REMOTE_CAPTURE_COMMANDS=(
    tcpdump
    tshark
    capinfos
)

###############################################################
# Replay Configuration
###############################################################

configured_replay_pcap() {

    local PCAP="${DEFAULT_PCAP:-}"

    [[ -n "$PCAP" ]] || return 1

    if [[ "$PCAP" = /* ]]; then
        printf "%s\n" "$PCAP"
    else
        printf "%s/%s\n" "$PCAP_DIR" "$PCAP"
    fi

}

###############################################################
# Internal Helpers
###############################################################

check_remote_command() {

    local NODE="$1"
    local CMD="$2"

    node_exec "$NODE" "command -v ${CMD} >/dev/null"

    if [[ $? -eq 0 ]]
    then
        log_success "$NODE : $CMD"
    else
        abort "$NODE : Missing command '$CMD'"
        return 1
    fi

}

###############################################################
# Root Privileges
###############################################################

check_root() {

    print_header "Checking Root Privileges"

    require_root

    log_success "Running as root"

}

###############################################################
# Configuration
###############################################################

check_configuration() {

    print_header "Checking Configuration"

    require_file "$HOSTS_CONFIG"
    require_file "$EXPERIMENT_CONFIG"

    log_success "Configuration files found"

}

check_replay_configuration() {

    local REPLAY_PCAP=""

    print_header "Checking Replay Configuration"

    require_variable REPLAY_TOOL
    require_variable PCAP_DIR
    require_variable DEFAULT_PCAP

    case "$REPLAY_TOOL" in
        tcpreplay)
            ;;
        *)
            abort "Unsupported replay tool: ${REPLAY_TOOL}"
            return 1
            ;;
    esac

    require_directory "$PCAP_DIR"

    REPLAY_PCAP="$(configured_replay_pcap)" || {
        abort "Replay PCAP is not configured."
        return 1
    }

    log_success "Replay Tool : ${REPLAY_TOOL}"
    log_success "Replay PCAP : ${REPLAY_PCAP}"

}

###############################################################
# Project Directories
###############################################################

check_directories() {

    print_header "Checking Project Directories"

    create_dir "$REPORTS_DIR"
    create_dir "$LOGS_DIR"
    create_dir "$PCAPS_DIR"

    log_success "Directories verified"

}

###############################################################
# Local Commands
###############################################################

check_commands() {

    print_header "Checking Local Commands"

    local CMD

    for CMD in "${REQUIRED_COMMANDS[@]}"
    do
        require_command "$CMD"
        log_success "$CMD"
    done

}

###############################################################
# SSH Connectivity
###############################################################

check_remote_nodes() {

    print_header "Checking Remote Nodes"

    check_all_nodes || abort "One or more nodes are unreachable."

}

###############################################################
# Remote Commands
###############################################################

check_remote_commands() {

    print_header "Checking Remote Commands"

    local NODE
    local CMD

    for NODE in "${NODES[@]}"
    do

        [[ "$NODE" == "ovs" ]] && continue

        for CMD in "${REMOTE_CAPTURE_COMMANDS[@]}"
        do
            check_remote_command "$NODE" "$CMD" || return 1
        done

    done

}

check_replay_tool() {

    print_header "Checking Replay Tool"

    check_remote_command attacker "$REPLAY_TOOL"

}

###############################################################
# Disk Space
###############################################################

check_disk_space() {

    print_header "Checking Disk Space"

    local FREE

    FREE=$(df -Pm "$REPORTS_DIR" | awk 'NR==2 {print $4}')

    if (( FREE < MIN_FREE_DISK_MB ))
    then
        abort "Only ${FREE} MB available."
    fi

    log_success "${FREE} MB available"

}

###############################################################
# OVS
###############################################################

check_ovs() {

    print_header "Checking Open vSwitch"

    ovs_exec "ovs-vsctl br-exists ${OVS_BRIDGE}"

    if [[ $? -eq 0 ]]
    then
        log_success "Bridge ${OVS_BRIDGE}"
    else
        abort "Bridge ${OVS_BRIDGE} not found."
        return 1
    fi

}

###############################################################
# Dataset / Replay PCAP
###############################################################

check_dataset() {

    print_header "Checking Dataset"

    local REPLAY_PCAP=""

    REPLAY_PCAP="$(configured_replay_pcap)" || {
        abort "Replay PCAP is not configured."
        return 1
    }

    tcpreplay_validate_pcap "$REPLAY_PCAP" >/dev/null || {
        abort "Invalid replay PCAP: ${REPLAY_PCAP}"
        return 1
    }

    log_success "$(basename "$REPLAY_PCAP")"

}

check_replay_pcap() {

    print_header "Checking Replay PCAP Access"

    local REPLAY_PCAP=""

    REPLAY_PCAP="$(configured_replay_pcap)" || {
        abort "Replay PCAP is not configured."
        return 1
    }

    attacker_exec "[ -f '$REPLAY_PCAP' ] && [ -r '$REPLAY_PCAP' ] && [ -s '$REPLAY_PCAP' ]" || {
        abort "Attacker cannot access replay PCAP: ${REPLAY_PCAP}"
        return 1
    }

    attacker_exec "capinfos '$REPLAY_PCAP' >/dev/null 2>&1" || {
        abort "Attacker cannot validate replay PCAP: ${REPLAY_PCAP}"
        return 1
    }

    log_success "$REPLAY_PCAP"

}

###############################################################
# Main
###############################################################

precheck() {

    check_root

    check_configuration

    check_replay_configuration

    check_directories

    check_commands

    check_remote_nodes

    check_remote_commands

    check_replay_tool

    check_disk_space

    check_ovs

    check_dataset

    check_replay_pcap

    print_header "Precheck Completed"

    log_success "Environment is ready."

}
