#!/usr/bin/env bash

set -euo pipefail

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "${FRAMEWORK_ROOT}/common/core/utils.sh"
source "${FRAMEWORK_ROOT}/common/core/precheck.sh"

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

print_header() { :; }
log_success() { :; }
log_error() { :; }
require_directory() { :; }
require_file() { :; }
require_variable() { :; }
require_root() { :; }
create_dir() { :; }
require_command() { :; }
check_all_nodes() { :; }
ovs_exec() { :; }
abort() { return 1; }

ORIGINAL_PCAP_DIR="$PCAP_DIR"
ORIGINAL_DEFAULT_PCAP="$DEFAULT_PCAP"
ORIGINAL_REPLAY_TOOL="$REPLAY_TOOL"
ORIGINAL_NODES=("${NODES[@]}")

PCAP_DIR="/tmp/datasets"
DEFAULT_PCAP="sample.pcap"
assert_equal "/tmp/datasets/sample.pcap" "$(configured_replay_pcap)" "configured_replay_pcap relative"

DEFAULT_PCAP="/var/tmp/sample.pcap"
assert_equal "/var/tmp/sample.pcap" "$(configured_replay_pcap)" "configured_replay_pcap absolute"

REPLAY_TOOL="unsupported"
set +e
check_replay_configuration >/dev/null 2>&1
unsupported_status=$?
set -e
assert_equal "1" "$unsupported_status" "check_replay_configuration unsupported tool"

REPLAY_TOOL="tcpreplay"
DEFAULT_PCAP="sample.pcap"
REMOTE_COMMANDS=()
LAST_LOCAL_PCAP=""
LAST_REMOTE_NODE=""
LAST_REMOTE_COMMAND=""

node_exec() {
    LAST_REMOTE_NODE="$1"
    LAST_REMOTE_COMMAND="$2"
    REMOTE_COMMANDS+=("$1::$2")
    return 0
}

attacker_exec() {
    LAST_REMOTE_COMMAND="$*"
    REMOTE_COMMANDS+=("attacker::$*")
    return 0
}

tcpreplay_validate_pcap() {
    LAST_LOCAL_PCAP="$1"
    return 0
}

NODES=(attacker target ids ovs)
check_remote_commands
assert_equal "9" "${#REMOTE_COMMANDS[@]}" "check_remote_commands command count"
assert_contains "${REMOTE_COMMANDS[*]}" "attacker::command -v tcpdump >/dev/null" "check_remote_commands attacker tcpdump"
assert_contains "${REMOTE_COMMANDS[*]}" "target::command -v tshark >/dev/null" "check_remote_commands target tshark"
assert_contains "${REMOTE_COMMANDS[*]}" "ids::command -v capinfos >/dev/null" "check_remote_commands ids capinfos"

REMOTE_COMMANDS=()
check_replay_tool
assert_equal "attacker" "$LAST_REMOTE_NODE" "check_replay_tool attacker node"
assert_equal "command -v tcpreplay >/dev/null" "$LAST_REMOTE_COMMAND" "check_replay_tool command"

check_dataset
assert_equal "/tmp/datasets/sample.pcap" "$LAST_LOCAL_PCAP" "check_dataset replay pcap path"

REMOTE_COMMANDS=()
check_replay_pcap
assert_contains "${REMOTE_COMMANDS[*]}" "attacker::[ -f '/tmp/datasets/sample.pcap' ] && [ -r '/tmp/datasets/sample.pcap' ] && [ -s '/tmp/datasets/sample.pcap' ]" "check_replay_pcap file access"
assert_contains "${REMOTE_COMMANDS[*]}" "attacker::capinfos '/tmp/datasets/sample.pcap' >/dev/null 2>&1" "check_replay_pcap capinfos"

PCAP_DIR="$ORIGINAL_PCAP_DIR"
DEFAULT_PCAP="$ORIGINAL_DEFAULT_PCAP"
REPLAY_TOOL="$ORIGINAL_REPLAY_TOOL"
NODES=("${ORIGINAL_NODES[@]}")

echo "precheck_test.sh: PASS"
