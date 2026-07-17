#!/usr/bin/env bash

###############################################################################
#
# IDS Benchmark Framework
#
# Module      : constants.sh
# Description : Global framework constants
#
###############################################################################

###############################################################################
# Generic Return Codes
###############################################################################

readonly SUCCESS=0
readonly FAILURE=1

###############################################################################
# Generic Error Codes
###############################################################################

readonly ERR_OK=0
readonly ERR_GENERAL=1
readonly ERR_INVALID_ARGUMENT=2
readonly ERR_COMMAND_NOT_FOUND=3
readonly ERR_FILE_NOT_FOUND=4
readonly ERR_FILE_NOT_READABLE=5
readonly ERR_INVALID_PCAP=6
readonly ERR_INTERFACE_NOT_FOUND=7
readonly ERR_INTERFACE_DOWN=8
readonly ERR_TIMEOUT=9
readonly ERR_PERMISSION_DENIED=10
readonly ERR_PROCESS_FAILED=11

###############################################################################
# Boolean Values
###############################################################################

readonly TRUE=1
readonly FALSE=0

###############################################################################
# Validation Results
###############################################################################

readonly PASS="PASS"
readonly FAIL="FAIL"
readonly UNKNOWN="UNKNOWN"

###############################################################################
# Replay Modes
###############################################################################

readonly REPLAY_MODE_PPS="pps"
readonly REPLAY_MODE_MBPS="mbps"
readonly REPLAY_MODE_TOPSPEED="topspeed"
readonly REPLAY_MODE_MULTIPLIER="multiplier"

###############################################################################
# Common Commands
###############################################################################

readonly CMD_TCPREPLAY="tcpreplay"
readonly CMD_TCPDUMP="tcpdump"
readonly CMD_CAPINFOS="capinfos"
readonly CMD_IP="ip"
readonly CMD_PING="ping"
readonly CMD_SHA256SUM="sha256sum"

###############################################################################
# Status Strings
###############################################################################

readonly STATUS_SUCCESS="SUCCESS"
readonly STATUS_FAILURE="FAILURE"

###############################################################################
# Common Values
###############################################################################

readonly EMPTY=""
readonly NOT_AVAILABLE="N/A"