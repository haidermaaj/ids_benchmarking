#!/usr/bin/env bash

# ============================================================
# IDS Benchmark Framework
# Common Utility Functions
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRAMEWORK_ROOT="$(dirname "$SCRIPT_DIR")"

# Load configuration files
source "$FRAMEWORK_ROOT/config/hosts.conf"
source "$FRAMEWORK_ROOT/config/experiment.conf"

timestamp() {
    date "$DATE_FORMAT"
}

run_id() {
    echo "$(timestamp)"
}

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

require_root() {
    if [[ $EUID -ne 0 ]]; then
        abort "This script must be run as root."
    fi
}

require_command() {

    local cmd="$1"

    if ! command -v "$cmd" >/dev/null 2>&1; then
        abort "Required command not found: $cmd"
    fi
}

create_dir() {
    mkdir -p "$1"
}

check_file() {

    local file="$1"

    [[ -f "$file" ]] || abort "File not found: $file"
}

check_directory() {

    local dir="$1"

    [[ -d "$dir" ]] || abort "Directory not found: $dir"
}

banner() {

cat <<EOF

============================================================
        $PROJECT_NAME
============================================================

Run ID : $(run_id)

============================================================

EOF

}