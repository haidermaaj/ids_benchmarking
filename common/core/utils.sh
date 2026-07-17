#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Core Utilities & Framework Bootstrap
# ============================================================

# ------------------------------------------------------------------
# Prevent multiple inclusion
# ------------------------------------------------------------------

[[ -n "${UTILS_LOADED:-}" ]] && return
UTILS_LOADED=1

# ------------------------------------------------------------------
# Framework Paths
# ------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

CONFIG_DIR="${FRAMEWORK_ROOT}/config"

COMMON_DIR="${FRAMEWORK_ROOT}/common"
CORE_DIR="${COMMON_DIR}/core"
REMOTE_DIR="${COMMON_DIR}/remote"
CAPTURE_DIR="${COMMON_DIR}/capture"
NETWORK_DIR="${COMMON_DIR}/network"
REPORT_MODULE_DIR="${COMMON_DIR}/report"

VALIDATION_DIR="${FRAMEWORK_ROOT}/validation"
EXPERIMENT_DIR="${FRAMEWORK_ROOT}/experiments"

REPORTS_DIR="${FRAMEWORK_ROOT}/reports"
LOGS_DIR="${FRAMEWORK_ROOT}/logs"
PCAPS_DIR="${FRAMEWORK_ROOT}/pcaps"

HOSTS_CONFIG="${CONFIG_DIR}/hosts.conf"
EXPERIMENT_CONFIG="${CONFIG_DIR}/experiment.conf"

# ------------------------------------------------------------------
# Load Configuration
# ------------------------------------------------------------------

[[ -f "$HOSTS_CONFIG" ]] || {
    echo "ERROR: Missing configuration file:"
    echo "  $HOSTS_CONFIG"
    exit 1
}

[[ -f "$EXPERIMENT_CONFIG" ]] || {
    echo "ERROR: Missing configuration file:"
    echo "  $EXPERIMENT_CONFIG"
    exit 1
}

source "$HOSTS_CONFIG"
source "$EXPERIMENT_CONFIG"

# ------------------------------------------------------------------
# Framework Initialization
# ------------------------------------------------------------------

framework_init() {

    require_directory "$CONFIG_DIR"

    require_file "$HOSTS_CONFIG"
    require_file "$EXPERIMENT_CONFIG"

    create_dir "$REPORTS_DIR"
    create_dir "$LOGS_DIR"
    create_dir "$PCAPS_DIR"

    require_variable PROJECT_NAME
    require_variable REPORT_ROOT
    require_variable LOG_ROOT

    require_variable ATTACKER_MGMT_IP
    require_variable TARGET_MGMT_IP
    require_variable IDS_MGMT_IP
    require_variable OVS_MGMT_IP

}

# ------------------------------------------------------------------
# General Helpers
# ------------------------------------------------------------------

timestamp() {

    date "$DATE_FORMAT"

}

run_id() {

    timestamp

}

platform() {

    uname -s

}

bash_version() {

    echo "$BASH_VERSION"

}

# ------------------------------------------------------------------
# Logging
# ------------------------------------------------------------------

print_header() {

    echo
    echo "============================================================"
    echo "$1"
    echo "============================================================"

}

log_info() {

    echo "[INFO]    $*"

}

log_success() {

    echo "[SUCCESS] $*"

}

log_warning() {

    echo "[WARNING] $*"

}

log_error() {

    echo "[ERROR]   $*" >&2

}

abort() {

    log_error "$*"
    exit 1

}

# ------------------------------------------------------------------
# Validation Helpers
# ------------------------------------------------------------------

require_root() {

    [[ $EUID -eq 0 ]] || abort "This script must be run as root."

}

require_command() {

    local CMD="$1"

    command -v "$CMD" >/dev/null 2>&1 \
        || abort "Required command not found: $CMD"

}

require_variable() {

    local VAR="$1"

    [[ -n "${!VAR:-}" ]] \
        || abort "Required variable '$VAR' is not defined."

}

require_file() {

    local FILE="$1"

    [[ -f "$FILE" ]] \
        || abort "Required file not found: $FILE"

}

require_directory() {

    local DIR="$1"

    [[ -d "$DIR" ]] \
        || abort "Required directory not found: $DIR"

}

# ------------------------------------------------------------------
# File Helpers
# ------------------------------------------------------------------

create_dir() {

    mkdir -p "$1"

}

# ------------------------------------------------------------------
# Banner
# ------------------------------------------------------------------

banner() {

cat <<EOF

============================================================
                ${PROJECT_NAME}
============================================================

Run ID      : $(run_id)
Hostname    : $(hostname)
User        : $(whoami)
Framework   : ${FRAMEWORK_ROOT}

============================================================

EOF

}