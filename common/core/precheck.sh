#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Environment Precheck Module
# ============================================================

source "${CORE_DIR}/utils.sh"
source "${CORE_DIR}/assert.sh"
source "${REMOTE_DIR}/nodes.sh"

#framework_init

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

    local REMOTE_COMMANDS=(
        tcpdump
        tshark
        capinfos
    )

    for NODE in "${NODES[@]}"
    do

        [[ "$NODE" == "ovs" ]] && continue

        for CMD in "${REMOTE_COMMANDS[@]}"
        do

            node_exec "$NODE" "command -v $CMD >/dev/null"

            if [[ $? -eq 0 ]]
            then
                log_success "$NODE : $CMD"
            else
                abort "$NODE : Missing command '$CMD'"
            fi

        done

    done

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
    fi

}

###############################################################
# Dataset
###############################################################

PCAP_DIR="/root/ids-benchmark-framework/datasets/CIC-DDoS2019"

PCAP_FILE="SAT-01-12-2018_0750.pcap"

check_dataset() {

    print_header "Checking Dataset"

    require_directory "$PCAP_DIR"

    require_file "${PCAP_DIR}/${PCAP_FILE}"

    if [[ ! -s "${PCAP_DIR}/${PCAP_FILE}" ]]; then
        abort "PCAP file is empty: ${PCAP_FILE}"
    fi

    log_success "${PCAP_FILE}"

}

###############################################################
# Main
###############################################################

precheck() {

    check_root

    check_configuration

    check_directories

    check_commands

    check_remote_nodes

    check_remote_commands

    check_disk_space

    check_ovs

    check_dataset

    print_header "Precheck Completed"

    log_success "Environment is ready."

}