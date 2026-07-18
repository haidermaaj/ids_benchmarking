#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Integration Test
# ============================================================

set -e

FRAMEWORK_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo
echo "============================================================"
echo " IDS Benchmark Framework Integration Test"
echo "============================================================"
echo

FAILED=0

check_script() {

    local FILE="$1"

    printf "%-60s" "$FILE"

    if bash -n "$FILE"
    then
        echo "[ OK ]"
    else
        echo "[FAIL]"
        FAILED=1
    fi

}

echo "Checking Bash syntax..."
echo

while read -r FILE
do
    check_script "$FILE"
done < <(find "$FRAMEWORK_ROOT/common" -name "*.sh" | sort)

while read -r FILE
do
    check_script "$FILE"
done < <(find "$FRAMEWORK_ROOT/tests" -name "*.sh" | sort)

while read -r FILE
do
    check_script "$FILE"
done < <(find "$FRAMEWORK_ROOT/validation" -name "*.sh" | sort)

echo
echo "------------------------------------------------------------"

echo "Checking configuration..."

bash -c "
source $FRAMEWORK_ROOT/common/core/utils.sh
framework_init
"

echo "[ OK ]"

echo
echo "------------------------------------------------------------"

echo "Loading modules..."

MODULES=(
core/utils.sh
core/logging.sh
core/assert.sh
core/precheck.sh

remote/ssh.sh
remote/nodes.sh

capture/capture.sh
capture/ovs.sh

network/network.sh
network/tcpreplay.sh
network/traffic.sh

report/report.sh
)

for MODULE in "${MODULES[@]}"
do

    printf "%-60s" "$MODULE"

    if bash -c "source $FRAMEWORK_ROOT/common/$MODULE"
    then
        echo "[ OK ]"
    else
        echo "[FAIL]"
        FAILED=1
    fi

done

echo

echo "------------------------------------------------------------"

echo "Checking SSH Connectivity..."

bash -c "
source $FRAMEWORK_ROOT/common/core/utils.sh
source $FRAMEWORK_ROOT/common/remote/ssh.sh
source $FRAMEWORK_ROOT/common/remote/nodes.sh

check_all_nodes
"

echo

echo "============================================================"

if [[ $FAILED -eq 0 ]]
then
    echo "Framework Status : PASS"
else
    echo "Framework Status : FAIL"
fi

echo "============================================================"

exit $FAILED
