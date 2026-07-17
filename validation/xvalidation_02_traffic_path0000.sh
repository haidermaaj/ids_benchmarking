#!/usr/bin/env bash

# ============================================================
# Experiment 0
# Validation 0.2
# Traffic Path Verification
# ============================================================

set -euo pipefail

###############################################################
# Framework
###############################################################

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

source "$SCRIPT_DIR/../common/core/utils.sh"
source "$SCRIPT_DIR/../common/core/logging.sh"
source "$SCRIPT_DIR/../common/core/assert.sh"
source "$SCRIPT_DIR/../common/core/precheck.sh"

source "$SCRIPT_DIR/../common/remote/ssh.sh"
source "$SCRIPT_DIR/../common/remote/nodes.sh"

source "$SCRIPT_DIR/../common/capture/capture.sh"
source "$SCRIPT_DIR/../common/capture/ovs.sh"

source "$SCRIPT_DIR/../common/network/network.sh"
source "$SCRIPT_DIR/../common/network/traffic.sh"

source "$SCRIPT_DIR/../common/report/report.sh"

###############################################################
# Global Variables
###############################################################

EXPERIMENT_NAME="Validation_02_Traffic_Path"

IDS_CAPTURE_PID=""
TARGET_CAPTURE_PID=""

IDS_PCAP="ids_capture.pcap"
TARGET_PCAP="target_capture.pcap"

###############################################################
# Stage 1
###############################################################

stage_initialize() {

    init_run "$EXPERIMENT_NAME"

    ovs_init

    report_init

    report_header "$EXPERIMENT_NAME"

}

###############################################################
# Stage 2
###############################################################

stage_precheck() {

    precheck

}

###############################################################
# Stage 3
###############################################################

stage_connectivity() {

    report_section "Connectivity"

    network_validate_path

}

###############################################################
# Stage 4
###############################################################

stage_collect_baseline() {

    ovs_before

}

###############################################################
# Stage 5
###############################################################

stage_capture_start() {

    IDS_CAPTURE_PID=$(
        capture_start \
        ids \
        "$IDS_MONITOR_IF" \
        "$IDS_PCAP"
    )

    TARGET_CAPTURE_PID=$(
        capture_start \
        target \
        "$TARGET_DATA_IF" \
        "$TARGET_PCAP"
    )

}

###############################################################
# Stage 6
###############################################################

stage_generate_traffic() {

    traffic_ping

}

###############################################################
# Stage 7
###############################################################

stage_capture_stop() {

    capture_stop ids "$IDS_CAPTURE_PID"

    capture_stop target "$TARGET_CAPTURE_PID"

}

###############################################################
# Stage 8
###############################################################

stage_collect_statistics() {

    ovs_after

    capture_fetch ids "$IDS_PCAP"

    capture_fetch target "$TARGET_PCAP"

}

###############################################################
# Stage 9
###############################################################

stage_analysis() {

    report_section "Analysis"

    report_item "Status" "Not Implemented (v1.0)"

}

###############################################################
# Stage 10
###############################################################

stage_finish() {

    report_finish

    finish_logging

}

###############################################################
# Main
###############################################################

main() {

    stage_initialize

    stage_precheck

    stage_connectivity

    stage_collect_baseline

    stage_capture_start

    stage_generate_traffic

    stage_capture_stop

    stage_collect_statistics

    stage_analysis

    stage_finish

}

main "$@"