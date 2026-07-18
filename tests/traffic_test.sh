#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# File        : traffic_test.sh
# Type        : Executable Test
# Description : Unit tests for the traffic facade.
#
###############################################################################

set -euo pipefail

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

TEST_DIR="/tmp/ids-benchmark-framework-traffic-test.$$"
MOCK_BIN_DIR="${TEST_DIR}/bin"
TCPREPLAY_ARGS_FILE="${TEST_DIR}/tcpreplay.args"
SAMPLE_PCAP="${TEST_DIR}/sample.pcap"
FAIL_OUTPUT_FILE="${TEST_DIR}/replay_fail.out"

mkdir -p "$MOCK_BIN_DIR" "$TEST_DIR"
trap 'rm -rf "$TEST_DIR"' EXIT

cat <<'MOCK' > "${MOCK_BIN_DIR}/tcpreplay"
#!/usr/bin/env bash
printf '%s\n' "$*" > "${TCPREPLAY_ARGS_FILE}"
cat <<'OUTPUT'
Actual: 42 packets (1337 bytes) sent in 0.50 seconds
Rated: 2674.0 Bps, 0.02 Mbps, 84.0 pps
Flows: 2 flows, 21 fps, 40 flow packets, 2 non-flow packets, 0 expired packets
Statistics for network device: lo
Successful packets: 42
Failed packets: 0
Truncated packets: 0
Retried packets (ENOBUFS): 0
Retried packets (EAGAIN): 0
OUTPUT
MOCK
chmod +x "${MOCK_BIN_DIR}/tcpreplay"

cat <<'MOCK' > "${MOCK_BIN_DIR}/capinfos"
#!/usr/bin/env bash
cat <<'OUTPUT'
File name: sample.pcap
Number of packets: 42
File size: 1337 bytes
Data size: 1024 bytes
Capture duration: 1.000000 seconds
SHA256: deadbeef
OUTPUT
MOCK
chmod +x "${MOCK_BIN_DIR}/capinfos"

cat <<'MOCK' > "${MOCK_BIN_DIR}/ip"
#!/usr/bin/env bash
if [[ "$1" == "link" && "$2" == "show" && "$3" == "dev" && "$4" == "lo" ]]
then
    cat <<'OUTPUT'
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN mode DEFAULT group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
OUTPUT
    exit 0
fi

exit 1
MOCK
chmod +x "${MOCK_BIN_DIR}/ip"

printf 'pcap-data\n' > "$SAMPLE_PCAP"

cat <<'OUTPUT' > "$FAIL_OUTPUT_FILE"
Actual: 42 packets (1337 bytes) sent in 0.50 seconds
Rated: 2674.0 Bps, 0.02 Mbps, 84.0 pps
Flows: 2 flows, 21 fps, 40 flow packets, 2 non-flow packets, 0 expired packets
Statistics for network device: lo
Successful packets: 41
Failed packets: 1
Truncated packets: 0
Retried packets (ENOBUFS): 0
Retried packets (EAGAIN): 0
OUTPUT

export TCPREPLAY_ARGS_FILE
export CMD_TCPREPLAY="${MOCK_BIN_DIR}/tcpreplay"
export CMD_CAPINFOS="${MOCK_BIN_DIR}/capinfos"
export CMD_IP="${MOCK_BIN_DIR}/ip"
export PATH="${MOCK_BIN_DIR}:$PATH"

source "$FRAMEWORK_ROOT/common/core/utils.sh"
source "$FRAMEWORK_ROOT/common/network/traffic.sh"

REPORTS_DIR="${TEST_DIR}/reports"
STATISTICS_DIR="${TEST_DIR}/statistics"
create_dir "$REPORTS_DIR"
create_dir "$STATISTICS_DIR"

ATTACKER_DATA_IF="lo"
REPLAY_TOOL="tcpreplay"
REPLAY_RATE_PPS="1000"
TRAFFIC_LAST_REPLAY_OUTPUT=""

###############################################################################
# Test Helpers
###############################################################################

abort() {
    echo "ABORT: $*" >&2
    return 1
}

attacker_exec() {
    bash -c "$1"
}

attacker_get() {
    cp "$1" "$2"
}

assert_equal() {
    local EXPECTED="$1"
    local ACTUAL="$2"
    local LABEL="$3"

    if [[ "$EXPECTED" != "$ACTUAL" ]]
    then
        echo "ASSERT FAIL [$LABEL]: expected '$EXPECTED' got '$ACTUAL'" >&2
        exit 1
    fi
}

assert_not_contains() {
    local HAYSTACK="$1"
    local NEEDLE="$2"
    local LABEL="$3"

    if [[ "$HAYSTACK" == *"$NEEDLE"* ]]
    then
        echo "ASSERT FAIL [$LABEL]: unexpected '$NEEDLE'" >&2
        exit 1
    fi
}

assert_contains() {
    local HAYSTACK="$1"
    local NEEDLE="$2"
    local LABEL="$3"

    if [[ "$HAYSTACK" != *"$NEEDLE"* ]]
    then
        echo "ASSERT FAIL [$LABEL]: missing '$NEEDLE'" >&2
        exit 1
    fi
}

extract_value() {
    local KEY="$1"
    local TEXT="$2"

    awk -F= -v search_key="$KEY" '$1 == search_key { print substr($0, length($1) + 2); exit }' <<< "$TEXT"
}

###############################################################################
# Test Cases
###############################################################################

traffic_replay "$SAMPLE_PCAP" > /dev/null

[[ -f "$TRAFFIC_LAST_REPLAY_OUTPUT" ]] || {
    echo "ASSERT FAIL [traffic_replay artifact]: missing replay artifact" >&2
    exit 1
}

assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--intf1=lo" "traffic_replay interface"
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--pps=1000" "traffic_replay pps"
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "$SAMPLE_PCAP" "traffic_replay pcap"
assert_contains "$TRAFFIC_LAST_REPLAY_OUTPUT" "$STATISTICS_DIR" "traffic_replay artifact directory"

stats_output="$(traffic_replay_statistics)"
assert_equal "42" "$(extract_value packets_sent "$stats_output")" "traffic_replay_statistics default packets_sent"
assert_equal "0" "$(extract_value failed_packets "$stats_output")" "traffic_replay_statistics default failed_packets"

verify_output="$(traffic_replay_verify)"
assert_equal "PASS" "$(extract_value result "$verify_output")" "traffic_replay_verify result"
assert_equal "42" "$(extract_value successful_packets "$verify_output")" "traffic_replay_verify successful_packets"

traffic_replay_mbps "$SAMPLE_PCAP" 25 > /dev/null
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--mbps=25" "traffic_replay_mbps rate"

traffic_tcpreplay "$SAMPLE_PCAP" "--pps=2000 --stats=1" > /dev/null
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--pps=2000" "traffic_tcpreplay legacy pps"
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--stats=1" "traffic_tcpreplay legacy extra option"

traffic_replay_loop "$SAMPLE_PCAP" 3 > /dev/null
assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--loop=3" "traffic_replay_loop loop option"

explicit_stats_output="$(traffic_replay_statistics "$TRAFFIC_LAST_REPLAY_OUTPUT")"
assert_equal "lo" "$(extract_value interface "$explicit_stats_output")" "traffic_replay_statistics explicit interface"

if traffic_replay_verify "$FAIL_OUTPUT_FILE" >/dev/null
then
    echo "ASSERT FAIL [traffic_replay_verify failure]: expected nonzero status" >&2
    exit 1
fi

shutdown_commands=""
attacker_exec() {
    shutdown_commands+=$(printf '%s
' "$1")
}

traffic_stop
assert_contains "$shutdown_commands" "pkill -x tcpreplay" "traffic_stop tcpreplay exact match"
assert_contains "$shutdown_commands" "pkill -x ping" "traffic_stop ping exact match"
assert_not_contains "$shutdown_commands" "pkill -f" "traffic_stop avoids broad match"

echo "traffic_test.sh: PASS"
