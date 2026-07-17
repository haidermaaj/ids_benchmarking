#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Packet Capture Module
# ============================================================

#source "${CORE_DIR}/utils.sh"
#source "${REMOTE_DIR}/nodes.sh"


###############################################################
# Configuration
###############################################################

REMOTE_CAPTURE_DIR="${REMOTE_CAPTURE_DIR:-/tmp}"


###############################################################
# Capture Metadata
###############################################################

CAPTURE_PACKET_COUNT=""
CAPTURE_FILE_SIZE=""
CAPTURE_DURATION=""
CAPTURE_AVG_PACKET_SIZE=""
CAPTURE_SHA256=""
CAPTURE_FIRST_PACKET=""
CAPTURE_LAST_PACKET=""


###############################################################
# Helpers
###############################################################

capture_remote_file() {

    local FILE="$1"

    echo "${REMOTE_CAPTURE_DIR}/${FILE}"

}

capture_pid_file() {

    local FILE="$1"

    echo "${REMOTE_CAPTURE_DIR}/${FILE}.pid"

}

###############################################################
# Start Capture
###############################################################

capture_start() {

    local NODE="$1"
    local IFACE="$2"
    local FILE="$3"
    local FILTER="${4:-}"

    local REMOTE_FILE
    local PID_FILE

    REMOTE_FILE=$(capture_remote_file "$FILE")
    PID_FILE=$(capture_pid_file "$FILE")

    node_exec "$NODE" "
rm -f '${REMOTE_FILE}' '${PID_FILE}'

tcpdump \
    -i '${IFACE}' \
    -U \
    -nn \
    -w '${REMOTE_FILE}' \
    ${FILTER} \
    >/dev/null 2>&1 &

echo \$! > '${PID_FILE}'

sleep 1

kill -0 \$(cat '${PID_FILE}') 2>/dev/null
"

}

###############################################################
# PID
###############################################################

capture_pid() {

    local NODE="$1"
    local FILE="$2"

    node_exec "$NODE" "cat '$(capture_pid_file "$FILE")'"

}

###############################################################
# Running
###############################################################

capture_running() {

    local NODE="$1"
    local FILE="$2"

    local PID

    PID=$(capture_pid "$NODE" "$FILE")

    node_exec "$NODE" "kill -0 ${PID} >/dev/null 2>&1"

}

###############################################################
# Stop Capture
###############################################################

capture_stop() {

    local NODE="$1"
    local FILE="$2"

    local PID

    PID=$(capture_pid "$NODE" "$FILE")

    node_exec "$NODE" "
kill -INT ${PID} 2>/dev/null || true

sleep 1

kill -0 ${PID} 2>/dev/null && kill -TERM ${PID} || true

sleep 1

kill -0 ${PID} 2>/dev/null && kill -KILL ${PID} || true

true
"

}

###############################################################
# Wait Until Exit
###############################################################

capture_wait() {

    local NODE="$1"
    local FILE="$2"
    local TIMEOUT="${3:-20}"

    local PID

    PID=$(capture_pid "$NODE" "$FILE")

    node_exec "$NODE" "
timeout ${TIMEOUT} bash -c '
while kill -0 ${PID} 2>/dev/null
do
    sleep 1
done
'
"

}

###############################################################
# Fetch Capture
###############################################################

capture_fetch() {

    local NODE="$1"
    local FILE="$2"

    node_get \
        "$NODE" \
        "$(capture_remote_file "$FILE")" \
        "${CAPTURE_DIR_RUN}/${FILE}"

}


###############################################################
# Validate Capture
###############################################################

capture_validate() {

    local FILE="$1"

    if ! capture_exists "$FILE"; then
        log_error "Capture file not found."
        return 1
    fi

    if [[ "$(capture_size "$FILE")" -eq 0 ]]; then
        log_error "Capture file is empty."
        return 1
    fi

    log_success "Capture validation completed."

    return 0
}

###############################################################
# Capture Metadata
###############################################################

collect_capture_metadata() {

    local FILE="$1"
    local PCAP="${CAPTURE_DIR_RUN}/${FILE}"
    local CAPINFO_OUTPUT

    [[ -f "$PCAP" ]] || return 1

    CAPINFO_OUTPUT="$(capinfos "$PCAP")"

    CAPTURE_PACKET_COUNT="$(awk -F': +' '$1=="Number of packets"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_FILE_SIZE="$(awk -F': +' '$1=="File size"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_DURATION="$(awk -F': +' '$1=="Capture duration"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_AVG_PACKET_SIZE="$(awk -F': +' '$1=="Average packet size"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_FIRST_PACKET="$(awk -F': +' '$1=="First packet time"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_LAST_PACKET="$(awk -F': +' '$1=="Last packet time"{print $2}' <<< "$CAPINFO_OUTPUT")"

    CAPTURE_SHA256="$(awk -F': +' '$1=="SHA256"{print $2}' <<< "$CAPINFO_OUTPUT")"

}

###############################################################
# Cleanup
###############################################################

capture_cleanup() {

    local NODE="$1"
    local FILE="$2"

    node_exec "$NODE" "
rm -f \
'$(capture_remote_file "$FILE")' \
'$(capture_pid_file "$FILE")'
"

}

###############################################################
# Exists
###############################################################

capture_exists() {

    local FILE="$1"

    [[ -f "${CAPTURE_DIR_RUN}/${FILE}" ]]

}

###############################################################
# Size
###############################################################

capture_size() {

    local FILE="$1"

    stat -c%s "${CAPTURE_DIR_RUN}/${FILE}"

}

###############################################################
# Information
###############################################################

capture_info() {

    local FILE="$1"

    echo
    echo "Capture File : ${CAPTURE_DIR_RUN}/${FILE}"

    if capture_exists "$FILE"
    then
        log_success "Capture exists."
        echo "Size : $(capture_size "$FILE") bytes"
    else
        log_error "Capture not found."
    fi

}

