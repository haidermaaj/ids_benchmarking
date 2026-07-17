#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# Module      : tcpreplay.sh
# Description : tcpreplay abstraction layer.
#
# Responsibilities
#   - Verify tcpreplay installation
#   - Validate replay interfaces
#   - Validate PCAP files
#   - Retrieve PCAP information
#   - Build tcpreplay commands
#   - Execute traffic replay
#   - Parse tcpreplay statistics
#   - Verify replay execution
#
# Design Rules
#   - No source statements
#   - No logging
#   - No reporting
#   - No exit calls
#   - No external library dependencies
#   - Return status via return code
#   - Return data via stdout
#
###############################################################################

###############################################################################
# Public API
###############################################################################
#
# tcpreplay_check
# tcpreplay_version
# tcpreplay_validate_interface
# tcpreplay_validate_pcap
# tcpreplay_pcap_info
# tcpreplay_run
# tcpreplay_statistics
# tcpreplay_verify
#
###############################################################################

###############################################################################
# tcpreplay_check
#
# Description:
#   Verify that required replay tools are installed.
#
# Arguments:
#   None
#
# Output:
#   Absolute path to tcpreplay binary.
#
# Returns:
#   SUCCESS
#   ERR_COMMAND_NOT_FOUND
###############################################################################

tcpreplay_check()
{
    local binary=""

    binary="$(command -v "$CMD_TCPREPLAY" 2>/dev/null)" \
        || return "$ERR_COMMAND_NOT_FOUND"

    [[ ! -x "$binary" ]] \
        && return "$ERR_COMMAND_NOT_FOUND"

    command -v "$CMD_CAPINFOS" >/dev/null 2>&1 \
        || return "$ERR_COMMAND_NOT_FOUND"

    printf "%s\n" "$binary"

    return "$SUCCESS"
}

###############################################################################
# tcpreplay_version
#
# Description:
#   Return installed tcpreplay version.
#
# Arguments:
#   None
#
# Output:
#   Version string.
#
# Returns:
#   SUCCESS
#   ERR_COMMAND_NOT_FOUND
#   ERR_GENERAL
###############################################################################

tcpreplay_version()
{
    local binary=""
    local version=""

    binary="$(tcpreplay_check)" \
        || return "$ERR_COMMAND_NOT_FOUND"

    version="$(
        "$binary" --version 2>/dev/null |
        head -n1 |
        awk '{print $2}'
    )"

    [[ -z "$version" ]] \
        && return "$ERR_GENERAL"

    printf "%s\n" "$version"

    return "$SUCCESS"
}

###############################################################################
# tcpreplay_validate_interface
#
# Description:
#   Validate replay network interface.
#
# Arguments:
#   $1 = interface name
#
# Output:
#   Interface name.
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_INTERFACE_NOT_FOUND
#   ERR_INTERFACE_DOWN
###############################################################################

tcpreplay_validate_interface()
{
    local interface="${1:-}"
    local state=""

    [[ -z "$interface" ]] \
        && return "$ERR_INVALID_ARGUMENT"

    [[ ! -d "/sys/class/net/$interface" ]] \
        && return "$ERR_INTERFACE_NOT_FOUND"

    [[ ! -r "/sys/class/net/$interface/operstate" ]] \
        && return "$ERR_INTERFACE_NOT_FOUND"

    state="$(<"/sys/class/net/$interface/operstate")"

    [[ "$state" != "up" ]] \
        && return "$ERR_INTERFACE_DOWN"

    printf "%s\n" "$interface"

    return "$SUCCESS"
}

###############################################################################
# tcpreplay_validate_pcap
#
# Description:
#   Validate PCAP file before replay.
#
# Arguments:
#   $1 = PCAP file.
#
# Output:
#   Absolute PCAP path.
#
# Returns:
#   SUCCESS
#   ERR_INVALID_ARGUMENT
#   ERR_FILE_NOT_FOUND
#   ERR_FILE_NOT_READABLE
#   ERR_INVALID_PCAP
###############################################################################

tcpreplay_validate_pcap()
{
    local pcap="${1:-}"
    local absolute_path=""

    [[ -z "$pcap" ]] \
        && return "$ERR_INVALID_ARGUMENT"

    [[ ! -f "$pcap" ]] \
        && return "$ERR_FILE_NOT_FOUND"

    [[ ! -r "$pcap" ]] \
        && return "$ERR_FILE_NOT_READABLE"

    [[ ! -s "$pcap" ]] \
        && return "$ERR_INVALID_PCAP"

    "$CMD_CAPINFOS" "$pcap" >/dev/null 2>&1 \
        || return "$ERR_INVALID_PCAP"

    if command -v realpath >/dev/null 2>&1; then
        absolute_path="$(realpath "$pcap")"
    else
        absolute_path="$(readlink -f "$pcap")"
    fi

    [[ -z "$absolute_path" ]] \
        && return "$ERR_GENERAL"

    printf "%s\n" "$absolute_path"

    return "$SUCCESS"
}

###############################################################################
# Internal Helper Functions
###############################################################################

# (Implemented in later sections.)

###############################################################################
# End of Part 1
###############################################################################