#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# File        : validation_03_tcpreplay_test.sh
# Type        : Executable Test
# Description : Integration-style tests for Validation_03 workflow sequencing.
#
###############################################################################

set -euo pipefail

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TRACE_FILE="/tmp/validation_03_tcpreplay_test.$$.trace"
ARTIFACT_ROOT="/tmp/validation_03_tcpreplay_artifacts.$$"
trap 'rm -f "$TRACE_FILE"; rm -rf "$ARTIFACT_ROOT"' EXIT

source "${FRAMEWORK_ROOT}/validation/validation_03_tcpreplay.sh"

###############################################################################
# Test Helpers
###############################################################################

record() {
    printf '%s\n' "$1" >> "$TRACE_FILE"
}

framework_init() { record "framework_init"; }
init_run() {
    record "init_run:$1"
    RUN_ID="run-001"
    RUN_NAME="${1}_run-001"
    RUN_DIR="/tmp/${RUN_NAME}"
    LOG_FILE="${RUN_DIR}.log"
    STATISTICS_DIR="$ARTIFACT_ROOT"
    mkdir -p "$STATISTICS_DIR"
}
start_logging() { record "start_logging:$1"; }
finish_logging() { record "finish_logging"; }
framework_banner() { record "framework_banner:$1:$2:$3"; }
log_section() { :; }
log_info() { :; }
log_success() { :; }
log_error() { record "log_error:$*"; }
precheck() { record "precheck"; }
configured_replay_pcap() { printf '/tmp/replay.pcap\n'; }
capture_start() { record "capture_start:$1:$2:$3"; }
capture_running() { record "capture_running:$1:$2"; }
capture_stop() { record "capture_stop:$1:$2"; }
capture_wait() { record "capture_wait:$1:$2"; }
capture_fetch() { record "capture_fetch:$1:$2"; }
capture_validate() { record "capture_validate:$1"; }
capture_cleanup() { record "capture_cleanup:$1:$2"; }
traffic_replay() {
    record "traffic_replay:$1"
    TRAFFIC_LAST_REPLAY_OUTPUT="/tmp/replay.output"
}
traffic_stop() { record "traffic_stop"; }
traffic_replay_statistics() {
    record "traffic_replay_statistics:$1"
    cat <<'OUTPUT'
interface=lo
packets_sent=42
successful_packets=42
failed_packets=0
OUTPUT
}
traffic_replay_verify() {
    record "traffic_replay_verify:$1"
    cat <<'OUTPUT'
output_file=/tmp/replay.output
packets_sent=42
successful_packets=42
failed_packets=0
result=PASS
OUTPUT
}
save_statistics() {
    local FILE="$1"
    shift
    record "save_statistics:$FILE"
    "$@" > "${STATISTICS_DIR}/${FILE}"
}

reset_state() {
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
    TRAFFIC_LAST_REPLAY_OUTPUT=""
}

assert_trace_equals() {
    local EXPECTED="$1"
    local ACTUAL=""

    ACTUAL="$(cat "$TRACE_FILE")"

    if [[ "$ACTUAL" != "$EXPECTED" ]]
    then
        echo "ASSERT FAIL [trace mismatch]" >&2
        echo "Expected:" >&2
        printf '%s\n' "$EXPECTED" >&2
        echo "Actual:" >&2
        printf '%s\n' "$ACTUAL" >&2
        exit 1
    fi
}

assert_file_contains() {
    local FILE="$1"
    local NEEDLE="$2"
    local LABEL="$3"

    if [[ ! -f "$FILE" ]]
    then
        echo "ASSERT FAIL [$LABEL]: missing file '$FILE'" >&2
        exit 1
    fi

    if ! grep -Fq "$NEEDLE" "$FILE"
    then
        echo "ASSERT FAIL [$LABEL]: missing '$NEEDLE'" >&2
        exit 1
    fi
}

###############################################################################
# Success Path
###############################################################################

: > "$TRACE_FILE"
rm -rf "$ARTIFACT_ROOT"
mkdir -p "$ARTIFACT_ROOT"

if ! ( reset_state; main ); then
    echo "ASSERT FAIL [success run]: main returned nonzero" >&2
    exit 1
fi

assert_trace_equals "framework_banner:Validation_03:TCP Replay Workflow Validation:1.0
framework_init
init_run:Validation_03
start_logging:TCP Replay Workflow Validation
framework_banner:Validation_03:TCP Replay Workflow Validation:1.0
precheck
capture_start:ids:${IDS_MONITOR_IF}:${IDS_CAPTURE_FILE}
capture_running:ids:${IDS_CAPTURE_FILE}
capture_start:target:${TARGET_DATA_IF}:${TARGET_CAPTURE_FILE}
capture_running:target:${TARGET_CAPTURE_FILE}
traffic_replay:/tmp/replay.pcap
capture_stop:ids:${IDS_CAPTURE_FILE}
capture_wait:ids:${IDS_CAPTURE_FILE}
capture_fetch:ids:${IDS_CAPTURE_FILE}
capture_validate:${IDS_CAPTURE_FILE}
capture_stop:target:${TARGET_CAPTURE_FILE}
capture_wait:target:${TARGET_CAPTURE_FILE}
capture_fetch:target:${TARGET_CAPTURE_FILE}
capture_validate:${TARGET_CAPTURE_FILE}
traffic_replay_statistics:/tmp/replay.output
save_statistics:${REPLAY_STATISTICS_ARTIFACT}
traffic_replay_verify:/tmp/replay.output
save_statistics:${REPLAY_VERIFICATION_ARTIFACT}
traffic_stop
capture_cleanup:ids:${IDS_CAPTURE_FILE}
capture_cleanup:target:${TARGET_CAPTURE_FILE}
finish_logging"

assert_file_contains \
    "${ARTIFACT_ROOT}/${REPLAY_STATISTICS_ARTIFACT}" \
    "packets_sent=42" \
    "replay statistics artifact"

assert_file_contains \
    "${ARTIFACT_ROOT}/${REPLAY_VERIFICATION_ARTIFACT}" \
    "result=PASS" \
    "replay verification artifact"

###############################################################################
# Failure Path
###############################################################################

traffic_replay_verify() {
    record "traffic_replay_verify:$1"
    cat <<'OUTPUT'
output_file=/tmp/replay.output
packets_sent=42
successful_packets=41
failed_packets=1
result=FAIL
OUTPUT
    return 1
}

: > "$TRACE_FILE"
rm -rf "$ARTIFACT_ROOT"
mkdir -p "$ARTIFACT_ROOT"

if ( reset_state; main ); then
    echo "ASSERT FAIL [failure run]: main returned zero" >&2
    exit 1
fi

assert_trace_equals "framework_banner:Validation_03:TCP Replay Workflow Validation:1.0
framework_init
init_run:Validation_03
start_logging:TCP Replay Workflow Validation
framework_banner:Validation_03:TCP Replay Workflow Validation:1.0
precheck
capture_start:ids:${IDS_MONITOR_IF}:${IDS_CAPTURE_FILE}
capture_running:ids:${IDS_CAPTURE_FILE}
capture_start:target:${TARGET_DATA_IF}:${TARGET_CAPTURE_FILE}
capture_running:target:${TARGET_CAPTURE_FILE}
traffic_replay:/tmp/replay.pcap
capture_stop:ids:${IDS_CAPTURE_FILE}
capture_wait:ids:${IDS_CAPTURE_FILE}
capture_fetch:ids:${IDS_CAPTURE_FILE}
capture_validate:${IDS_CAPTURE_FILE}
capture_stop:target:${TARGET_CAPTURE_FILE}
capture_wait:target:${TARGET_CAPTURE_FILE}
capture_fetch:target:${TARGET_CAPTURE_FILE}
capture_validate:${TARGET_CAPTURE_FILE}
traffic_replay_statistics:/tmp/replay.output
save_statistics:${REPLAY_STATISTICS_ARTIFACT}
traffic_replay_verify:/tmp/replay.output
save_statistics:${REPLAY_VERIFICATION_ARTIFACT}
log_error:Validation failed during Phase 6: Replay Verification (status 1).
traffic_stop
capture_cleanup:ids:${IDS_CAPTURE_FILE}
capture_cleanup:target:${TARGET_CAPTURE_FILE}
finish_logging"

assert_file_contains \
    "${ARTIFACT_ROOT}/${REPLAY_VERIFICATION_ARTIFACT}" \
    "result=FAIL" \
    "failed replay verification artifact"

echo "validation_03_tcpreplay_test.sh: PASS"
