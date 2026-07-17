#!/usr/bin/env bash

source common/core/utils.sh
source common/core/logging.sh
source common/core/assert.sh
source common/core/precheck.sh

source common/remote/ssh.sh
source common/remote/nodes.sh

source common/capture/capture.sh
source common/capture/ovs.sh

source common/network/network.sh
source common/network/traffic.sh

source common/report/report.sh

echo "Framework loaded successfully."
