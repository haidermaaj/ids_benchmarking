#!/usr/bin/env bash

set -euo pipefail

FRAMEWORK_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

source "$FRAMEWORK_ROOT/common/core/utils.sh"
source "$FRAMEWORK_ROOT/common/core/logging.sh"
source "$FRAMEWORK_ROOT/common/core/assert.sh"

source "$FRAMEWORK_ROOT/common/remote/ssh.sh"
source "$FRAMEWORK_ROOT/common/remote/nodes.sh"

source "$FRAMEWORK_ROOT/common/capture/capture.sh"

source "$FRAMEWORK_ROOT/common/network/traffic.sh"

framework_init

print_header "Smoke Test"

###############################################################
# Hostnames
###############################################################

echo
echo "===== Remote Nodes ====="

for NODE in "${NODES[@]}"
do

    printf "%-12s : " "$NODE"

    node_hostname "$NODE"

done

###############################################################
# Start Capture
###############################################################

echo
echo "===== Starting Capture ====="

capture_start ids "$IDS_MONITOR_IF" smoke_ids.pcap

sleep 2

###############################################################
# Generate Traffic
###############################################################

echo
echo "===== Generating ICMP ====="

traffic_ping "$TARGET_DATA_IP" 10

###############################################################
# Stop Capture
###############################################################

echo
echo "===== Stopping Capture ====="

capture_stop ids smoke_ids.pcap

capture_wait ids smoke_ids.pcap

###############################################################
# Fetch
###############################################################

echo
echo "===== Fetch Capture ====="

mkdir -p /tmp/framework-test

CAPTURE_DIR_RUN="/tmp/framework-test"

capture_fetch ids smoke_ids.pcap

###############################################################
# Verify
###############################################################

echo
echo "===== Verify ====="

if capture_exists smoke_ids.pcap
then
    echo "PASS"
    ls -lh /tmp/framework-test/smoke_ids.pcap
else
    echo "FAIL"
    exit 1
fi

###############################################################
# Cleanup
###############################################################

capture_cleanup ids smoke_ids.pcap

echo
echo "Smoke Test PASSED"