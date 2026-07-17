#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Remote SSH Module
# ============================================================

source "${CORE_DIR}/utils.sh"

framework_init

SSH_OPTIONS=(
    -o BatchMode=yes
    -o StrictHostKeyChecking=no
    -o UserKnownHostsFile=/dev/null
    -o ConnectTimeout="${SSH_TIMEOUT}"
    -o LogLevel=ERROR
)

###############################################################
# Execute Command
###############################################################

ssh_exec() {

    local HOST="$1"
    shift

    ssh \
        "${SSH_OPTIONS[@]}" \
        "${SSH_USER}@${HOST}" \
        "$@"

}

###############################################################
# Background Command
###############################################################

ssh_exec_bg() {

    local HOST="$1"
    shift

    ssh \
        "${SSH_OPTIONS[@]}" \
        "${SSH_USER}@${HOST}" \
        "$@" &

}

###############################################################
# Copy Local → Remote
###############################################################

scp_put() {

    local LOCAL="$1"
    local HOST="$2"
    local REMOTE="$3"

    scp \
        "${SSH_OPTIONS[@]}" \
        "$LOCAL" \
        "${SSH_USER}@${HOST}:${REMOTE}"

}

###############################################################
# Copy Remote → Local
###############################################################

scp_get() {

    local HOST="$1"
    local REMOTE="$2"
    local LOCAL="$3"

    scp \
        "${SSH_OPTIONS[@]}" \
        "${SSH_USER}@${HOST}:${REMOTE}" \
        "$LOCAL"

}

###############################################################
# SSH Availability
###############################################################

ssh_available() {

    local HOST="$1"

    ssh_exec "$HOST" "echo ok" >/dev/null 2>&1

}

###############################################################
# Wait Until Reachable
###############################################################

ssh_wait() {

    local HOST="$1"
    local RETRIES=30

    while (( RETRIES > 0 ))
    do

        if ssh_available "$HOST"
        then
            return 0
        fi

        sleep 2

        ((RETRIES--))

    done

    return 1

}

###############################################################
# Remote File Exists
###############################################################

ssh_file_exists() {

    local HOST="$1"
    local FILE="$2"

    ssh_exec "$HOST" "[ -f '$FILE' ]"

}

###############################################################
# Remote Directory Exists
###############################################################

ssh_directory_exists() {

    local HOST="$1"
    local DIR="$2"

    ssh_exec "$HOST" "[ -d '$DIR' ]"

}