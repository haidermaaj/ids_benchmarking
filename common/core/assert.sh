#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Assertion Module
# ============================================================

source "${CORE_DIR}/utils.sh"

#framework_init

# ------------------------------------------------------------------
# Counters
# ------------------------------------------------------------------

ASSERT_TOTAL=0
ASSERT_PASS=0
ASSERT_FAIL=0

# ------------------------------------------------------------------
# Internal Helpers
# ------------------------------------------------------------------

_assert_pass() {

    ((ASSERT_TOTAL++))
    ((ASSERT_PASS++))

    log_success "$1"

    return 0

}

_assert_fail() {

    ((ASSERT_TOTAL++))
    ((ASSERT_FAIL++))

    log_error "$1"

    return 1

}

# ------------------------------------------------------------------
# Generic Assertions
# ------------------------------------------------------------------

assert_true() {

    local STATUS="$1"
    local MESSAGE="$2"

    if [[ "$STATUS" -eq 0 ]]; then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE"
    fi

}

assert_false() {

    local STATUS="$1"
    local MESSAGE="$2"

    if [[ "$STATUS" -ne 0 ]]; then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE"
    fi

}

assert_equal() {

    local EXPECTED="$1"
    local ACTUAL="$2"
    local MESSAGE="$3"

    if [[ "$EXPECTED" == "$ACTUAL" ]]; then
        _assert_pass "$MESSAGE"
        return 0
    else
        _assert_fail "$MESSAGE (expected=${EXPECTED}, actual=${ACTUAL})"
        return 1
    fi

}

assert_not_equal() {

    local FIRST="$1"
    local SECOND="$2"
    local MESSAGE="$3"

    if [[ "$FIRST" != "$SECOND" ]]; then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE"
    fi

}

# ------------------------------------------------------------------
# Numeric Assertions
# ------------------------------------------------------------------

assert_zero() {

    local VALUE="$1"
    local MESSAGE="$2"

    if (( VALUE == 0 )); then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE (value=${VALUE})"
    fi

}

assert_greater_than() {

    local VALUE="$1"
    local LIMIT="$2"
    local MESSAGE="$3"

    if (( VALUE > LIMIT )); then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE (value=${VALUE}, limit=${LIMIT})"
    fi

}

assert_less_than() {

    local VALUE="$1"
    local LIMIT="$2"
    local MESSAGE="$3"

    if (( VALUE < LIMIT )); then
        _assert_pass "$MESSAGE"
    else
        _assert_fail "$MESSAGE (value=${VALUE}, limit=${LIMIT})"
    fi

}

# ------------------------------------------------------------------
# Files
# ------------------------------------------------------------------

assert_file_exists() {

    local FILE="$1"

    [[ -f "$FILE" ]]

    assert_true $? "File exists: $FILE"

}

assert_directory_exists() {

    local DIR="$1"

    [[ -d "$DIR" ]]

    assert_true $? "Directory exists: $DIR"

}

assert_command_exists() {

    local CMD="$1"

    command -v "$CMD" >/dev/null 2>&1

    assert_true $? "Command available: $CMD"

}

# ------------------------------------------------------------------
# Network
# ------------------------------------------------------------------

assert_ping() {

    local IP="$1"

    ping -c 3 "$IP" >/dev/null 2>&1

    assert_true $? "Ping ${IP}"

}

assert_packet_difference() {

    local SENT="$1"
    local RECEIVED="$2"
    local TOLERANCE="$3"

    local DIFF=$(( SENT - RECEIVED ))

    (( DIFF < 0 )) && DIFF=$(( -DIFF ))

    if (( DIFF <= TOLERANCE )); then
        _assert_pass "Packet difference (${DIFF}) within tolerance"
    else
        _assert_fail "Packet difference (${DIFF}) exceeds tolerance"
    fi

}

# ------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------

assert_summary() {

    echo
    echo "============================================================"
    echo "Assertion Summary"
    echo "============================================================"

    printf "%-10s : %d\n" "Total" "$ASSERT_TOTAL"
    printf "%-10s : %d\n" "PASS"  "$ASSERT_PASS"
    printf "%-10s : %d\n" "FAIL"  "$ASSERT_FAIL"

    echo

    if (( ASSERT_FAIL == 0 )); then
        log_success "Overall Result: PASS"
        return 0
    else
        log_error "Overall Result: FAIL"
        return 1
    fi

}

# ------------------------------------------------------------------
# Reset Counters
# ------------------------------------------------------------------

assert_reset() {

    ASSERT_TOTAL=0
    ASSERT_PASS=0
    ASSERT_FAIL=0

}