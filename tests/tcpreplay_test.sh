#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# File        : tcpreplay_test.sh
# Type        : Executable Test
# Description : Regression tests for the low-level tcpreplay adapter.
#
###############################################################################

set -euo pipefail

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$(mktemp -d)"
MOCK_BIN_DIR="${TEST_DIR}/bin"
SAMPLE_PCAP="${TEST_DIR}/sample.pcap"
REPLAY_OUTPUT_FILE="${TEST_DIR}/replay.output"

###############################################################################
# Test Lifecycle
###############################################################################

cleanup() {
    rm -rf "$TEST_DIR"
}

trap cleanup EXIT

mkdir -p "$MOCK_BIN_DIR"

###############################################################################
# Mock Commands
###############################################################################

cat > "${MOCK_BIN_DIR}/capinfos" <<'MOCK_CAPINFOS'
#!/usr/bin/env bash

cat <<'OUT'
File name:           sample.pcap
File type:           pcap
File encapsulation:  Ethernet
Number of packets:   42
File size:           3360 bytes
Capture duration:    0.250000 seconds
First packet time:   2024-01-01 00:00:00.000000
Last packet time:    2024-01-01 00:00:00.250000
SHA256:              deadbeef
OUT
MOCK_CAPINFOS

cat > "${MOCK_BIN_DIR}/tcpreplay" <<'MOCK_TCPREPLAY'
#!/usr/bin/env bash

if [[ "${1:-}" == "--version" ]]; then
    echo "tcpreplay version 4.4.3"
    exit 0
fi

: "${TCPREPLAY_ARGS_FILE:?}"
printf '%s\n' "$@" > "$TCPREPLAY_ARGS_FILE"

cat <<'OUT'
Actual:     42 packets (3,360 bytes) sent in 0.25 seconds
Rated:      107,520.0 bps, 0.10 Mbps, 168.00 pps
    Flows:      3 flows, 12.00 fps, 42 flow packets, 0 unique non-flow packets
    Statistics for network device: lo
    Successful packets:   42
    Failed packets:       0
    Truncated packets:    0
    Retried packets (ENOBUFS): 0
    Retried packets (EAGAIN):  0
OUT
MOCK_TCPREPLAY

cat > "${MOCK_BIN_DIR}/ip" <<'MOCK_IP'
#!/usr/bin/env bash

if [[ "$1" == "link" && "$2" == "show" && "$3" == "dev" && "$4" == "lo" ]]; then
    cat <<'OUT'
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN mode DEFAULT group default
OUT
    exit 0
fi

exit 1
MOCK_IP

chmod +x "${MOCK_BIN_DIR}/capinfos" "${MOCK_BIN_DIR}/tcpreplay" "${MOCK_BIN_DIR}/ip"

export CMD_CAPINFOS="${MOCK_BIN_DIR}/capinfos"
export CMD_TCPREPLAY="${MOCK_BIN_DIR}/tcpreplay"
export CMD_IP="${MOCK_BIN_DIR}/ip"
export PATH="${MOCK_BIN_DIR}:$PATH"
export TCPREPLAY_ARGS_FILE="${TEST_DIR}/tcpreplay.args"

printf 'pcap-data' > "$SAMPLE_PCAP"

source "${FRAMEWORK_ROOT}/common/network/tcpreplay.sh"

###############################################################################
# Test Helpers
###############################################################################

assert_equal() {
    local expected="$1"
    local actual="$2"
    local message="$3"

    if [[ "$expected" != "$actual" ]]; then
        echo "FAIL: ${message} (expected=${expected}, actual=${actual})" >&2
        exit 1
    fi
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local message="$3"

    if [[ "$haystack" != *"$needle"* ]]; then
        echo "FAIL: ${message} (missing=${needle})" >&2
        exit 1
    fi
}

extract_value() {
    local key="$1"
    local text="$2"

    awk -F= -v search_key="$key" '
        $1 == search_key {
            print substr($0, length($1) + 2)
            exit
        }
    ' <<< "$text"
}

###############################################################################
# main
###############################################################################

main() {
    local check_output=""
    local version_output=""
    local validated_pcap=""
    local validated_interface=""
    local pcap_info_output=""
    local stats_output=""
    local verify_output=""
    local missing_stats_status=0
    local verify_status=0
    local invalid_mode_status=0

    check_output="$(tcpreplay_check)"
    assert_equal "${MOCK_BIN_DIR}/tcpreplay" "$check_output" "tcpreplay_check"

    version_output="$(tcpreplay_version)"
    assert_equal "4.4.3" "$version_output" "tcpreplay_version"

    validated_pcap="$(tcpreplay_validate_pcap "$SAMPLE_PCAP")"
    assert_equal "$SAMPLE_PCAP" "$validated_pcap" "tcpreplay_validate_pcap"

    validated_interface="$(tcpreplay_validate_interface lo)"
    assert_equal "lo" "$validated_interface" "tcpreplay_validate_interface"

    pcap_info_output="$(tcpreplay_pcap_info "$SAMPLE_PCAP")"
    assert_equal "42" "$(extract_value packet_count "$pcap_info_output")" "tcpreplay_pcap_info packet_count"
    assert_equal "deadbeef" "$(extract_value sha256 "$pcap_info_output")" "tcpreplay_pcap_info sha256"

    tcpreplay_run lo "$SAMPLE_PCAP" pps 1000 > "$REPLAY_OUTPUT_FILE"
    assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--intf1=lo" "tcpreplay_run interface option"
    assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--pps=1000" "tcpreplay_run pps option"
    assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "$SAMPLE_PCAP" "tcpreplay_run pcap argument"

    tcpreplay_run lo "$SAMPLE_PCAP" topspeed "" --stats=1 > /dev/null
    assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--topspeed" "tcpreplay_run topspeed option"
    assert_contains "$(cat "$TCPREPLAY_ARGS_FILE")" "--stats=1" "tcpreplay_run extra argument"

    stats_output="$(tcpreplay_statistics "$REPLAY_OUTPUT_FILE")"
    assert_equal "lo" "$(extract_value interface "$stats_output")" "tcpreplay_statistics interface"
    assert_equal "42" "$(extract_value packets_sent "$stats_output")" "tcpreplay_statistics packets_sent"
    assert_equal "3360" "$(extract_value bytes_sent "$stats_output")" "tcpreplay_statistics bytes_sent"
    assert_equal "0.25" "$(extract_value duration_seconds "$stats_output")" "tcpreplay_statistics duration_seconds"
    assert_equal "107520.0" "$(extract_value rated_bps "$stats_output")" "tcpreplay_statistics rated_bps"
    assert_equal "0.10" "$(extract_value rated_mbps "$stats_output")" "tcpreplay_statistics rated_mbps"
    assert_equal "168.00" "$(extract_value rated_pps "$stats_output")" "tcpreplay_statistics rated_pps"
    assert_equal "3" "$(extract_value flows "$stats_output")" "tcpreplay_statistics flows"
    assert_equal "42" "$(extract_value flow_packets "$stats_output")" "tcpreplay_statistics flow_packets"
    assert_equal "0" "$(extract_value non_flow_packets "$stats_output")" "tcpreplay_statistics non_flow_packets"
    assert_equal "42" "$(extract_value successful_packets "$stats_output")" "tcpreplay_statistics successful_packets"
    assert_equal "0" "$(extract_value failed_packets "$stats_output")" "tcpreplay_statistics failed_packets"
    assert_equal "0" "$(extract_value truncated_packets "$stats_output")" "tcpreplay_statistics truncated_packets"
    assert_equal "0" "$(extract_value retried_enobufs "$stats_output")" "tcpreplay_statistics retried_enobufs"
    assert_equal "0" "$(extract_value retried_eagain "$stats_output")" "tcpreplay_statistics retried_eagain"

    set +e
    tcpreplay_statistics "${TEST_DIR}/missing.output" >/dev/null
    missing_stats_status=$?
    set -e
    assert_equal "4" "$missing_stats_status" "tcpreplay_statistics missing file status"

    verify_output="$(tcpreplay_verify 42 42 42 0)"
    assert_equal "PASS" "$(extract_value result "$verify_output")" "tcpreplay_verify pass result"

    set +e
    tcpreplay_verify 42 40 42 1 >/dev/null
    verify_status=$?
    set -e
    assert_equal "1" "$verify_status" "tcpreplay_verify failure status"

    set +e
    tcpreplay_run lo "$SAMPLE_PCAP" invalid_mode 100 >/dev/null
    invalid_mode_status=$?
    set -e
    assert_equal "2" "$invalid_mode_status" "tcpreplay_run invalid mode status"

    echo "tcpreplay_test.sh: PASS"
}

main "$@"
