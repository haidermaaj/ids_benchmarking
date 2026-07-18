#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# File        : validation_03_tcpreplay.sh
# Type        : Executable Validation
# Description : Validation_03 replay workflow coordinator.
#
# Responsibilities
#   - Coordinate Validation_03 phase sequencing
#   - Call framework services for replay, capture, and verification
#   - Preserve replay evidence in the active run directory
#   - Update validation state from service-level replay verification results
#
###############################################################################

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

source "${FRAMEWORK_ROOT}/common/core/utils.sh"
source "${FRAMEWORK_ROOT}/common/core/logging.sh"
source "${FRAMEWORK_ROOT}/common/core/precheck.sh"
source "${FRAMEWORK_ROOT}/common/capture/capture.sh"
source "${FRAMEWORK_ROOT}/common/network/traffic.sh"

###############################################################################
# Metadata
###############################################################################

readonly EXPERIMENT_ID="Validation_03"
readonly EXPERIMENT_NAME="TCP Replay Workflow Validation"
readonly FRAMEWORK_VERSION="1.0"

###############################################################################
# Artifact Names
###############################################################################

readonly REPLAY_STATISTICS_ARTIFACT="replay_statistics.txt"
readonly REPLAY_VERIFICATION_ARTIFACT="replay_verification.txt"

###############################################################################
# Runtime State
###############################################################################

RESULT="UNKNOWN"
CURRENT_PHASE="Not Started"
LOGGING_ACTIVE=0
IDS_CAPTURE_STARTED=0
TARGET_CAPTURE_STARTED=0
CAPTURES_COLLECTED=0
REPLAY_ATTEMPTED=0
CLEANUP_COMPLETE=0
REPLAY_PCAP=""
REPLAY_OUTPUT_FILE=""
REPLAY_VERIFICATION_RESULT="UNKNOWN"

###############################################################################
# Internal Helpers
###############################################################################

###############################################################################
# _validation_extract_value
#
# Description:
#   Extract a value from key/value output returned by framework services.
#
# Arguments:
#   $1 = key
#   $2 = text containing key/value pairs
#
# Output:
#   Matching value when found.
###############################################################################

_validation_extract_value() {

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
# complete_capture_phase
#
# Description:
#   Stop, wait for, fetch, and validate one capture artifact.
#
# Arguments:
#   $1 = node role
#   $2 = capture file name
###############################################################################

complete_capture_phase() {

    local NODE="$1"
    local FILE="$2"

    capture_stop "$NODE" "$FILE" || return $?
    capture_wait "$NODE" "$FILE" || return $?
    capture_fetch "$NODE" "$FILE" || return $?
    capture_validate "$FILE" || return $?

}

###############################################################################
# cleanup_capture_phase
#
# Description:
#   Release capture resources safely during cleanup.
#
# Arguments:
#   $1 = node role
#   $2 = capture file name
#   $3 = capture started flag
###############################################################################

cleanup_capture_phase() {

    local NODE="$1"
    local FILE="$2"
    local STARTED="$3"

    [[ "$STARTED" -eq 1 ]] || return 0

    if [[ "$CAPTURES_COLLECTED" -eq 0 ]]
    then
        capture_stop "$NODE" "$FILE" || true
        capture_wait "$NODE" "$FILE" || true
    fi

    capture_cleanup "$NODE" "$FILE" || true

}

###############################################################################
# Workflow Phases
###############################################################################

###############################################################################
# initialize
#
# Description:
#   Initialize framework services and run logging.
###############################################################################

initialize() {

    CURRENT_PHASE="Initialize"

    framework_init || return $?
    init_run "$EXPERIMENT_ID" || return $?
    start_logging "$EXPERIMENT_NAME" || return $?

    LOGGING_ACTIVE=1
    RESULT="IN_PROGRESS"

    framework_banner \
        "$EXPERIMENT_ID" \
        "$EXPERIMENT_NAME" \
        "$FRAMEWORK_VERSION"

    log_info "Run Directory : ${RUN_DIR}"
    log_info "Log File      : ${LOG_FILE}"

}

###############################################################################
# phase_precheck
#
# Description:
#   Execute environment and replay prechecks.
###############################################################################

phase_precheck() {

    CURRENT_PHASE="Phase 1: Precheck"

    log_section "$CURRENT_PHASE"
    precheck || return $?

}

###############################################################################
# phase_capture_start
#
# Description:
#   Start validation captures on IDS and target nodes.
###############################################################################

phase_capture_start() {

    CURRENT_PHASE="Phase 2: Start Capture"

    log_section "$CURRENT_PHASE"

    capture_start ids "$IDS_MONITOR_IF" "$IDS_CAPTURE_FILE" || return $?
    IDS_CAPTURE_STARTED=1
    capture_running ids "$IDS_CAPTURE_FILE" || return $?

    capture_start target "$TARGET_DATA_IF" "$TARGET_CAPTURE_FILE" || return $?
    TARGET_CAPTURE_STARTED=1
    capture_running target "$TARGET_CAPTURE_FILE" || return $?

    log_success "Validation captures started."

}

###############################################################################
# phase_replay
#
# Description:
#   Execute replay through the traffic facade.
###############################################################################

phase_replay() {

    CURRENT_PHASE="Phase 3: Replay Traffic"

    log_section "$CURRENT_PHASE"

    REPLAY_PCAP="$(configured_replay_pcap)" || return $?
    REPLAY_ATTEMPTED=1

    log_info "Replay PCAP : ${REPLAY_PCAP}"

    traffic_replay "$REPLAY_PCAP" || return $?

    REPLAY_OUTPUT_FILE="${TRAFFIC_LAST_REPLAY_OUTPUT:-}"

    [[ -n "$REPLAY_OUTPUT_FILE" ]] || return 1

    log_success "Replay phase completed."

}

###############################################################################
# phase_capture_stop
#
# Description:
#   Stop and collect validation captures.
###############################################################################

phase_capture_stop() {

    CURRENT_PHASE="Phase 4: Stop Capture"

    log_section "$CURRENT_PHASE"

    complete_capture_phase ids "$IDS_CAPTURE_FILE" || return $?
    complete_capture_phase target "$TARGET_CAPTURE_FILE" || return $?

    CAPTURES_COLLECTED=1

    log_success "Validation captures collected."

}

###############################################################################
# phase_collect_evidence
#
# Description:
#   Collect replay statistics artifacts through the traffic facade.
###############################################################################

phase_collect_evidence() {

    local REPLAY_STATISTICS_OUTPUT=""

    CURRENT_PHASE="Phase 5: Collect Replay Evidence"

    log_section "$CURRENT_PHASE"

    REPLAY_STATISTICS_OUTPUT="$(traffic_replay_statistics "$REPLAY_OUTPUT_FILE")" || return $?
    save_statistics \
        "$REPLAY_STATISTICS_ARTIFACT" \
        printf "%s\n" "$REPLAY_STATISTICS_OUTPUT" || return $?

    log_success "Replay evidence collected."

}

###############################################################################
# phase_replay_verification
#
# Description:
#   Verify replay success through the traffic facade.
###############################################################################

phase_replay_verification() {

    local REPLAY_VERIFICATION_OUTPUT=""
    local VERIFY_STATUS=0

    CURRENT_PHASE="Phase 6: Replay Verification"

    log_section "$CURRENT_PHASE"

    REPLAY_VERIFICATION_OUTPUT="$(traffic_replay_verify "$REPLAY_OUTPUT_FILE")" || VERIFY_STATUS=$?

    save_statistics \
        "$REPLAY_VERIFICATION_ARTIFACT" \
        printf "%s\n" "$REPLAY_VERIFICATION_OUTPUT" || return $?

    REPLAY_VERIFICATION_RESULT="$(
        _validation_extract_value result "$REPLAY_VERIFICATION_OUTPUT"
    )"

    if [[ "$VERIFY_STATUS" -ne 0 || "$REPLAY_VERIFICATION_RESULT" != "PASS" ]]
    then
        RESULT="FAIL"
        return 1
    fi

    RESULT="REPLAY_VERIFIED"

    log_success "Replay verification passed."

}

###############################################################################
# phase_deferred_steps
#
# Description:
#   Record intentionally deferred work for later milestones.
###############################################################################

phase_deferred_steps() {

    CURRENT_PHASE="Deferred Phases"

    log_section "$CURRENT_PHASE"
    log_info "Packet comparison is deferred to a later milestone."
    log_info "Analysis is deferred to a later milestone."
    log_info "Reporting is deferred to a later milestone."

}

###############################################################################
# phase_finalize
#
# Description:
#   Finalize the validation state after successful replay verification.
###############################################################################

phase_finalize() {

    CURRENT_PHASE="Phase 7: Finalize"

    log_section "$CURRENT_PHASE"

    RESULT="PASS"

    log_success "Validation replay verification completed."

}

###############################################################################
# Error Handling
###############################################################################

###############################################################################
# error_handler
#
# Description:
#   Update workflow state and emit a failure log entry.
#
# Arguments:
#   $1 = failing exit status
###############################################################################

error_handler() {

    local STATUS="$1"

    if [[ "$RESULT" != "FAIL" ]]
    then
        RESULT="FAILED"
    fi

    if [[ "$LOGGING_ACTIVE" -eq 1 ]]
    then
        log_error "Validation failed during ${CURRENT_PHASE} (status ${STATUS})."
    fi

}

###############################################################################
# cleanup
#
# Description:
#   Release replay and capture resources safely.
###############################################################################

cleanup() {

    local CLEANUP_STATUS=0

    trap - EXIT

    [[ "$CLEANUP_COMPLETE" -eq 0 ]] || return 0
    CLEANUP_COMPLETE=1

    set +e

    if [[ "$REPLAY_ATTEMPTED" -eq 1 ]]
    then
        traffic_stop || CLEANUP_STATUS=1
    fi

    cleanup_capture_phase ids "$IDS_CAPTURE_FILE" "$IDS_CAPTURE_STARTED"
    cleanup_capture_phase target "$TARGET_CAPTURE_FILE" "$TARGET_CAPTURE_STARTED"

    if [[ "$LOGGING_ACTIVE" -eq 1 ]]
    then
        finish_logging || CLEANUP_STATUS=1
    fi

    return "$CLEANUP_STATUS"

}

###############################################################################
# Main Workflow
###############################################################################

###############################################################################
# run_validation_03
#
# Description:
#   Execute the Validation_03 workflow.
###############################################################################

run_validation_03() {

    framework_banner \
        "$EXPERIMENT_ID" \
        "$EXPERIMENT_NAME" \
        "$FRAMEWORK_VERSION"

    initialize || return $?
    phase_precheck || return $?
    phase_capture_start || return $?
    phase_replay || return $?
    phase_capture_stop || return $?
    phase_collect_evidence || return $?
    phase_replay_verification || return $?
    phase_deferred_steps || return $?
    phase_finalize || return $?

}

###############################################################################
# main
#
# Description:
#   Install lifecycle traps and run the validation workflow.
###############################################################################

main() {

    local STATUS=0

    trap cleanup EXIT

    run_validation_03 "$@"
    STATUS=$?

    if [[ "$STATUS" -ne 0 ]]
    then
        error_handler "$STATUS"
        return "$STATUS"
    fi

}

###############################################################################
# Entry Point
###############################################################################

if [[ "${BASH_SOURCE[0]}" == "$0" ]]
then
    main "$@"
fi
