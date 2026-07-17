#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Open vSwitch Module
# ============================================================

source "${CORE_DIR}/utils.sh"
source "${REMOTE_DIR}/nodes.sh"

framework_init

###############################################################
# OVS Information
###############################################################

ovs_version() {

    ovs_exec "ovs-vsctl --version"

}

ovs_show() {

    ovs_exec "ovs-vsctl show"

}

ovs_interfaces() {

    ovs_exec "ovs-vsctl list interface"

}

ovs_flows() {

    ovs_exec "ovs-ofctl dump-flows ${OVS_BRIDGE}"

}

ovs_ports() {

    ovs_exec "ovs-ofctl dump-ports ${OVS_BRIDGE}"

}

ovs_port_description() {

    ovs_exec "ovs-ofctl dump-ports-desc ${OVS_BRIDGE}"

}

###############################################################
# Interface Mapping
###############################################################

ovs_ofport() {

    local IFACE="$1"

    ovs_exec \
        "ovs-vsctl get Interface ${IFACE} ofport"

}

###############################################################
# Save Snapshot
###############################################################

ovs_snapshot() {

    local PREFIX="$1"

    save_ovs "${PREFIX}_show.txt" ovs_show

    save_ovs "${PREFIX}_ports.txt" ovs_ports

    save_ovs "${PREFIX}_flows.txt" ovs_flows

    save_ovs "${PREFIX}_interfaces.txt" ovs_interfaces

    save_ovs "${PREFIX}_ports_desc.txt" ovs_port_description

}

###############################################################
# Before Experiment
###############################################################

ovs_before() {

    print_header "Collecting OVS Baseline"

    ovs_snapshot before

}

###############################################################
# After Experiment
###############################################################

ovs_after() {

    print_header "Collecting OVS Final State"

    ovs_snapshot after

}

###############################################################
# Summary
###############################################################

ovs_summary() {

cat <<EOF

============================================================
Open vSwitch
============================================================

Bridge : ${OVS_BRIDGE}

Version:

$(ovs_version)

============================================================

EOF

}