#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Logging Module
# ============================================================

source "${CORE_DIR}/utils.sh"

framework_init

# ------------------------------------------------------------------
# Global Variables
# ------------------------------------------------------------------

RUN_ID=""
RUN_NAME=""
RUN_DIR=""

LOG_FILE=""

REPORT_DIR=""
STATISTICS_DIR=""
CAPTURE_DIR_RUN=""
OVS_DIR=""

START_TIME=0
END_TIME=0

# ------------------------------------------------------------------
# Initialize Run
# ------------------------------------------------------------------

init_run() {

    local EXPERIMENT="$1"

    RUN_ID="$(run_id)"
    RUN_NAME="${EXPERIMENT}_${RUN_ID}"

    RUN_DIR="${REPORTS_DIR}/${RUN_NAME}"

    REPORT_DIR="${RUN_DIR}/report"
    STATISTICS_DIR="${RUN_DIR}/statistics"
    CAPTURE_DIR_RUN="${RUN_DIR}/captures"
    OVS_DIR="${RUN_DIR}/ovs"

    create_dir "$RUN_DIR"
    create_dir "$REPORT_DIR"
    create_dir "$STATISTICS_DIR"
    create_dir "$CAPTURE_DIR_RUN"
    create_dir "$OVS_DIR"

    LOG_FILE="${LOGS_DIR}/${RUN_NAME}.log"

}

# ------------------------------------------------------------------
# Start Logging
# ------------------------------------------------------------------

start_logging() {

    START_TIME=$(date +%s)

    exec > >(tee -a "$LOG_FILE") 2>&1

    banner

    log_info "Experiment : $1"
    log_info "Run ID     : $RUN_ID"
    log_info "Started    : $(date)"
    echo

}

# ------------------------------------------------------------------
# Finish Logging
# ------------------------------------------------------------------

finish_logging() {

    END_TIME=$(date +%s)

    local DURATION=$((END_TIME - START_TIME))

    echo
    echo "============================================================"
    echo "Experiment Completed"
    echo "============================================================"

    log_info "Finished : $(date)"
    log_info "Duration : ${DURATION} seconds"

    echo
    echo "Artifacts"
    echo "---------"

    echo "Run Directory : ${RUN_DIR}"
    echo "Log File      : ${LOG_FILE}"
    echo "Reports       : ${REPORT_DIR}"
    echo "Statistics    : ${STATISTICS_DIR}"
    echo "Captures      : ${CAPTURE_DIR_RUN}"
    echo "OVS           : ${OVS_DIR}"

    echo

}

# ------------------------------------------------------------------
# Sections
# ------------------------------------------------------------------

log_section() {

    echo
    echo "------------------------------------------------------------"
    echo "$1"
    echo "------------------------------------------------------------"

}

# ------------------------------------------------------------------
# Command Logging
# ------------------------------------------------------------------

log_command() {

    echo
    echo "[COMMAND] $*"

}

# ------------------------------------------------------------------
# Save Command Output
# ------------------------------------------------------------------

save_output() {

    local FILE="$1"

    shift

    "$@" > "$FILE"

}

# ------------------------------------------------------------------
# Save Report
# ------------------------------------------------------------------

save_report() {

    local FILE="$1"

    shift

    "$@" > "${REPORT_DIR}/${FILE}"

}

# ------------------------------------------------------------------
# Save Statistics
# ------------------------------------------------------------------

save_statistics() {

    local FILE="$1"

    shift

    "$@" > "${STATISTICS_DIR}/${FILE}"

}

# ------------------------------------------------------------------
# Save OVS Information
# ------------------------------------------------------------------

save_ovs() {

    local FILE="$1"

    shift

    "$@" > "${OVS_DIR}/${FILE}"

}


###############################################################
# Framework Banner
###############################################################

framework_banner() {

    local experiment_id="$1"
    local experiment_name="$2"
    local framework_version="$3"

cat <<EOF

============================================================
 IDS Benchmark Framework
============================================================

 Experiment : ${experiment_id}

 Title      : ${experiment_name}

 Framework  : ${framework_version}

============================================================

EOF

}
