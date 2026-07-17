#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Reporting Module
# ============================================================

source "${CORE_DIR}/utils.sh"

framework_init

###############################################################
# Files
###############################################################

REPORT_TEXT=""
REPORT_JSON=""

JSON_DATA=()

###############################################################
# Initialize
###############################################################

report_init() {

    REPORT_TEXT="${REPORT_DIR}/report.txt"
    REPORT_JSON="${REPORT_DIR}/report.json"

    : > "$REPORT_TEXT"
    : > "$REPORT_JSON"

    JSON_DATA=()

}

###############################################################
# Header
###############################################################

report_header() {

cat >> "$REPORT_TEXT" <<EOF
============================================================
${PROJECT_NAME}
============================================================

Experiment : $1
Run ID     : ${RUN_ID}
Started    : $(date)

============================================================

EOF

}

###############################################################
# Section
###############################################################

report_section() {

cat >> "$REPORT_TEXT" <<EOF

------------------------------------------------------------
$1
------------------------------------------------------------

EOF

}

###############################################################
# Key / Value
###############################################################

report_item() {

printf "%-35s : %s\n" "$1" "$2" >> "$REPORT_TEXT"

}

###############################################################
# Metric
###############################################################

report_metric() {

    local NAME="$1"
    local VALUE="$2"
    local UNIT="${3:-}"

    if [[ -n "$UNIT" ]]; then
        printf "%-35s : %s %s\n" \
            "$NAME" \
            "$VALUE" \
            "$UNIT" \
            >> "$REPORT_TEXT"
    else
        printf "%-35s : %s\n" \
            "$NAME" \
            "$VALUE" \
            >> "$REPORT_TEXT"
    fi

}

###############################################################
# PASS / FAIL
###############################################################

report_result() {

printf "%-35s : %s\n" \
"Result" \
"$1" \
>> "$REPORT_TEXT"

}

###############################################################
# JSON
###############################################################

report_json_string() {

JSON_DATA+=("\"$1\":\"$2\"")

}

report_json_number() {

JSON_DATA+=("\"$1\":$2")

}

###############################################################
# Write JSON
###############################################################

report_write_json() {

echo "{" > "$REPORT_JSON"

local LAST=$(( ${#JSON_DATA[@]} - 1 ))

for i in "${!JSON_DATA[@]}"
do

    if [[ $i -eq $LAST ]]
    then
        echo "  ${JSON_DATA[$i]}" >> "$REPORT_JSON"
    else
        echo "  ${JSON_DATA[$i]}," >> "$REPORT_JSON"
    fi

done

echo "}" >> "$REPORT_JSON"

}

###############################################################
# Finish
###############################################################

report_finish() {

cat >> "$REPORT_TEXT" <<EOF

============================================================
Finished

$(date)

============================================================

EOF

    report_write_json

}


###############################################################
# Experiment Metadata
###############################################################

collect_experiment_metadata() {

    report_section "Experiment Metadata"

    report_metric "Experiment ID"      "$EXPERIMENT_ID"
    report_metric "Experiment Name"    "$EXPERIMENT_NAME"
    report_metric "Framework Version"  "$FRAMEWORK_VERSION"

    report_metric "Run ID"             "$RUN_ID"
    report_metric "Start Time"         "$RUN_START_TIME"

    report_metric "Hostname"           "$(hostname)"
    report_metric "Kernel Version"     "$(uname -r)"
    report_metric "Current User"       "$(whoami)"

    if [[ -f /etc/os-release ]]; then
        local OS_NAME
        OS_NAME="$(grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')"
        report_metric "Operating System" "$OS_NAME"
    fi

    report_metric "Framework Root" "$FRAMEWORK_ROOT"

}

###############################################################
# Host Baseline
###############################################################

collect_host_baseline() {

    report_section "Host Baseline"

    ###########################################################
    # CPU
    ###########################################################

    report_metric "CPU Model" \
        "$(lscpu | awk -F: '/Model name/ {gsub(/^[ \t]+/, "", $2); print $2}')"

    report_metric "CPU Cores" \
        "$(nproc)"

    report_metric "CPU Usage" \
        "$(top -bn1 | awk '/Cpu\(s\)/ {print 100-$8}')" "%"

    ###########################################################
    # Memory
    ###########################################################

    report_metric "Memory Total" \
        "$(free -h | awk '/^Mem:/ {print $2}')"

    report_metric "Memory Used" \
        "$(free -h | awk '/^Mem:/ {print $3}')"

    report_metric "Memory Free" \
        "$(free -h | awk '/^Mem:/ {print $4}')"

    ###########################################################
    # Storage
    ###########################################################

    report_metric "Disk Usage" \
        "$(df -h / | awk 'NR==2 {print $5}')"

    report_metric "Disk Available" \
        "$(df -h / | awk 'NR==2 {print $4}')"

    ###########################################################
    # System
    ###########################################################

    report_metric "Load Average" \
        "$(cut -d' ' -f1-3 /proc/loadavg)"

    report_metric "Uptime" \
        "$(uptime -p)"

}

###############################################################
# Network Baseline
###############################################################

collect_network_baseline() {

    report_section "Network Baseline"

    report_metric "Interface" \
        "$ATTACKER_DATA_IF"

    report_metric "Link State" \
        "$(network_interface_state attacker "$ATTACKER_DATA_IF")"

    report_metric "MTU" \
        "$(network_interface_mtu attacker "$ATTACKER_DATA_IF")"

    report_metric "Speed" \
        "$(network_interface_speed attacker "$ATTACKER_DATA_IF")" "Mb/s"

    report_metric "Duplex" \
        "$(network_interface_duplex attacker "$ATTACKER_DATA_IF")"

    report_metric "RX Packets" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" rx_packets)"

    report_metric "TX Packets" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" tx_packets)"

    report_metric "RX Errors" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" rx_errors)"

    report_metric "TX Errors" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" tx_errors)"

    report_metric "RX Dropped" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" rx_dropped)"

    report_metric "TX Dropped" \
        "$(network_interface_stat attacker "$ATTACKER_DATA_IF" tx_dropped)"

}


###############################################################
# Open vSwitch Baseline
###############################################################

collect_ovs_baseline() {

    report_section "Open vSwitch Baseline"

    report_metric "Status" "Not Implemented"

}


###############################################################
# Dataset Metadata
###############################################################

collect_dataset_metadata() {

    report_section "Dataset Metadata"

    report_metric "Status" "Not Implemented"

}


###############################################################
# IDS Baseline
###############################################################

collect_ids_baseline() {

    report_section "IDS Baseline"

    report_metric "Status" "Not Implemented"

}

###############################################################
# Baseline Validation
###############################################################

validate_baseline() {

    log_info "Validating baseline..."

    return 0

}

###############################################################
# Baseline Report
###############################################################

report_baseline() {

    log_info "Baseline report completed."

    return 0

}


###############################################################
# Capture Validation
###############################################################

report_capture_validation() {

    report_section "Capture Validation"

    report_metric "Capture File"         "$CAPTURE_FILE"
    report_metric "Number of Packets"    "$CAPTURE_PACKET_COUNT"
    report_metric "File Size"            "$CAPTURE_FILE_SIZE"
    report_metric "Capture Duration"     "$CAPTURE_DURATION"
    report_metric "Average Packet Size"  "$CAPTURE_AVG_PACKET_SIZE"
    report_metric "First Packet Time"    "$CAPTURE_FIRST_PACKET"
    report_metric "Last Packet Time"     "$CAPTURE_LAST_PACKET"
    report_metric "SHA256"               "$CAPTURE_SHA256"

}

