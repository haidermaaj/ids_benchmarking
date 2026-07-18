# Framework API

## 1. Introduction

This document defines the public API surface of the IDS Benchmark Framework.

Only documented public APIs should be called by validation scripts.

## 2. Design Principles

- Validation scripts coordinate workflow and call public framework services.
- High-level services own orchestration.
- Low-level adapters own tool-specific logic.
- Public functions return status via return code and data via stdout.
- Public APIs must remain backward compatible unless an approved change says otherwise.

## 3. Framework Architecture

The governing architecture is defined in `docs/ARCHITECTURE.md`.

The mandatory replay path is:

```text
Validation
    ↓
traffic.sh
    ↓
tcpreplay.sh
    ↓
nodes.sh
    ↓
ssh.sh
```

Validation scripts must not call `tcpreplay.sh` directly.

Validation scripts must not call `ssh.sh` directly.

## 4. Naming Convention

- `core/*` exposes framework bootstrap and cross-cutting helpers.
- `remote/*` exposes transport and node-role APIs.
- `network/*` exposes network and traffic APIs.
- `capture/*` exposes packet-capture APIs.
- `report/*` exposes reporting APIs.
- `validation/*` contains executable validation workflows, not reusable libraries.

## 5. Module APIs

### 5.1 Core API

Representative public APIs:

- `framework_init`
- `create_dir`
- `print_header`
- `log_info`
- `log_success`
- `log_warning`
- `log_error`
- `abort`
- `run_id`

### 5.2 Remote API

`ssh.sh` owns transport APIs:

- `ssh_exec`
- `ssh_exec_bg`
- `scp_put`
- `scp_get`
- `ssh_available`
- `ssh_wait`
- `ssh_file_exists`
- `ssh_directory_exists`

`nodes.sh` owns node-role APIs:

- `node_exec`
- `node_get`
- `node_put`
- `attacker_exec`
- `target_exec`
- `ids_exec`
- `ovs_exec`
- `attacker_get`
- `target_get`
- `ids_get`
- `ovs_get`
- `check_all_nodes`
- `node_hostname`

### 5.3 Network API

`tcpreplay.sh` is a low-level tool adapter. It owns:

- `tcpreplay_check`
- `tcpreplay_version`
- `tcpreplay_validate_interface`
- `tcpreplay_validate_pcap`
- `tcpreplay_pcap_info`
- `tcpreplay_run`
- `tcpreplay_statistics`
- `tcpreplay_verify`

These APIs are reusable library functions and are not intended to be called by validation scripts directly.

### 5.4 Traffic API

`traffic.sh` is the only high-level traffic service.

Validation scripts should use `traffic.sh` for replay and traffic generation.

Public traffic APIs:

- `traffic_ping`
- `traffic_ping_flood`
- `traffic_arp`
- `traffic_tcp`
- `traffic_udp`
- `traffic_tcpreplay`
- `traffic_replay`
- `traffic_replay_pps`
- `traffic_replay_mbps`
- `traffic_replay_loop`
- `traffic_replay_statistics`
- `traffic_replay_verify`
- `traffic_wait`
- `traffic_stop`
- `traffic_check_pcap`
- `traffic_summary`

Replay API ownership rules:

- `traffic.sh` resolves framework configuration.
- `traffic.sh` coordinates remote replay execution on the attacker node.
- `traffic.sh` manages replay output artifacts.
- `traffic.sh` delegates replay validation and statistics parsing to `tcpreplay.sh`.
- `traffic.sh` preserves backward-compatible wrapper APIs for existing callers.

### 5.5 Capture API

Representative public APIs:

- `capture_start`
- `capture_stop`
- `capture_wait`
- `capture_fetch`
- `capture_exists`
- `capture_packet_count`

### 5.6 OVS API

Representative public APIs:

- `ovs_before`
- `ovs_after`

### 5.7 Report API

Representative public APIs:

- `report_header`
- `report_metric`
- `report_footer`

## 6. Common Return Codes

Return codes follow the shared framework constants where available.

Tool adapters may define safe internal fallbacks so they remain sourceable in isolation.

## 7. Directory Contract

Framework run artifacts are created under the configured reports and logs roots.

Traffic replay artifacts follow these rules:

- if `STATISTICS_DIR` is defined for the current run, replay output artifacts are stored there
- otherwise, replay output artifacts are stored under `reports/traffic/`

## 8. Module Dependency Graph

```text
validation/*
    ↓
common/network/traffic.sh
    ↓
common/network/tcpreplay.sh
    ↓
common/remote/nodes.sh
    ↓
common/remote/ssh.sh
```

## 9. Validation Script Contract

Validation scripts must:

- source and use public framework services
- coordinate phases only
- avoid transport-specific code
- avoid tool-specific replay command construction

Validation scripts must not:

- call `tcpreplay.sh` directly
- call `ssh.sh` directly
- duplicate replay orchestration that belongs in `traffic.sh`

## 10. Coding Standards

- Keep public APIs small and stable.
- Prefer internal helpers over expanding public surface area.
- Keep orchestration in high-level modules and tool logic in low-level adapters.
- Preserve backward compatibility unless explicitly approved otherwise.

## 11. Version History

- 2026-07-18: documented the frozen replay facade architecture and the Milestone 3 `traffic.sh` replay API contract.
