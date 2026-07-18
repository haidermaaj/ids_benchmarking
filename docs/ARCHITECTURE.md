# IDS Benchmark Framework
## Architecture

Version: 1.0

---

# Purpose

This document defines the governing architecture of the IDS Benchmark Framework.

It is authoritative for:

- module boundaries
- allowed dependency directions
- public API ownership
- layering rules
- traffic replay architecture
- validation responsibilities

All future code must follow this architecture unless an explicit architectural change is reviewed, approved, and documented.

---

# Design Principles

The framework follows these design principles:

- strict layered architecture
- single responsibility per module
- explicit module ownership
- configuration-driven behaviour
- reusable libraries below orchestration scripts
- validation scripts as workflow coordinators only
- no hidden transport logic inside validation scripts
- no tool-specific logic inside high-level experiment workflows

Architecture decisions must prefer:

- maintainability
- reproducibility
- reliability
- extensibility
- clear reasoning

---

# Layered Architecture

The framework is organized into layers.

Higher layers may depend on lower layers only when explicitly allowed.

Lower layers must never depend on higher layers.

The intended structure is:

```text
Validation Scripts
    ↓
High-Level Services
    ↓
Tool Adapters / Domain Libraries
    ↓
Node Abstractions
    ↓
Transport Layer
    ↓
Operating System / External Tools
```

---

# Core Layering Rules

The following layering is mandatory for traffic replay:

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

This architecture is frozen unless explicitly changed through architectural review and approval.

---

# Module Responsibilities

## Validation Scripts

Location:

- `validation/`

Responsibility:

- coordinate experiment phases
- call public framework APIs
- define experiment-specific workflow
- perform phase ordering
- combine results into a final validation outcome

Validation scripts must not:

- call `tcpreplay.sh` directly
- call `ssh.sh` directly
- embed transport logic
- duplicate reusable traffic, capture, or report logic
- implement tool-specific command construction when a library already owns it

---

## traffic.sh

Location:

- `common/network/traffic.sh`

Responsibility:

- act as the only high-level traffic service
- expose framework-facing traffic APIs
- orchestrate replay on logical nodes
- select replay behaviour from configuration
- coordinate remote replay execution
- collect replay artifacts needed by validations
- hide low-level replay implementation details from validations

`traffic.sh` owns high-level traffic orchestration.

Validation scripts must call `traffic.sh`, not `tcpreplay.sh`.

---

## tcpreplay.sh

Location:

- `common/network/tcpreplay.sh`

Responsibility:

- provide a low-level tcpreplay tool adapter
- validate replay interfaces
- validate replay PCAP files
- build tcpreplay options
- execute tcpreplay locally
- parse tcpreplay statistics
- verify replay results at the tool level

`tcpreplay.sh` is not a workflow layer.

It must remain:

- low-level
- reusable
- transport-agnostic
- logging-free
- reporting-free
- independent from validation scripts

It must not know about:

- attacker vs target vs ids roles
- SSH
- report directories
- validation phase ordering

---

## nodes.sh

Location:

- `common/remote/nodes.sh`

Responsibility:

- abstract node roles such as attacker, target, ids, and ovs
- resolve node management IP addresses
- dispatch logical node execution
- abstract copy-to/from-node operations

`nodes.sh` is the node-role abstraction layer.

Higher layers must use node roles, not raw SSH targets.

---

## ssh.sh

Location:

- `common/remote/ssh.sh`

Responsibility:

- provide transport-level SSH and SCP execution
- own SSH options
- provide connectivity and low-level remote file checks

`ssh.sh` is the transport layer.

It must not contain experiment logic, replay logic, validation logic, or reporting logic.

---

## precheck.sh

Location:

- `common/core/precheck.sh`

Responsibility:

- validate that the environment is ready before a validation or experiment runs
- validate configuration, tools, node reachability, replay prerequisites, OVS availability, dataset availability, and attacker access to replay inputs

`precheck.sh` may depend on lower-level services needed for environment checks, but it must not become a reporting or experiment orchestration layer.

---

## capture.sh

Location:

- `common/capture/capture.sh`

Responsibility:

- start and stop packet capture
- fetch capture artifacts
- validate fetched captures
- extract capture metadata

Capture responsibilities must remain separate from traffic generation and replay parsing.

---

## report.sh

Location:

- `common/report/report.sh`

Responsibility:

- write experiment and validation reports
- format structured text and JSON outputs
- render collected data into report artifacts

Reporting must not:

- execute replay
- control validation phases
- perform transport actions directly

---

## logging.sh

Location:

- `common/core/logging.sh`

Responsibility:

- initialize run directories
- manage log and artifact paths
- save command output and artifact files
- expose framework banners and run-level logging helpers

Logging must remain an infrastructure concern, not a validation concern.

---

# Module Dependency Diagram

```text
validation/*
    ↓
common/core/precheck.sh
common/core/logging.sh
common/core/assert.sh
common/network/traffic.sh
common/network/network.sh
common/capture/capture.sh
common/capture/ovs.sh
common/report/report.sh
    ↓
common/network/tcpreplay.sh
common/remote/nodes.sh
common/core/utils.sh
    ↓
common/remote/ssh.sh
    ↓
OS commands / remote commands / external tools
```

Replay-specific dependency path:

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

---

# Allowed Dependency Directions

Allowed:

- validation scripts -> high-level framework services
- `traffic.sh` -> `tcpreplay.sh`
- `traffic.sh` -> `nodes.sh`
- `nodes.sh` -> `ssh.sh`
- `precheck.sh` -> lower-level services required for readiness checks
- `report.sh` -> utility and data-producing libraries when rendering reports

Not allowed:

- validation scripts -> `tcpreplay.sh`
- validation scripts -> `ssh.sh`
- validation scripts -> raw `ssh` or `scp`
- `tcpreplay.sh` -> `traffic.sh`
- `tcpreplay.sh` -> `ssh.sh`
- `tcpreplay.sh` -> reporting or logging modules
- `ssh.sh` -> higher-level framework modules
- reporting modules -> replay execution modules for control flow

---

# Public API Ownership

Public API ownership must be respected.

## Validation-Owned Concerns

Validation scripts own:

- phase ordering
- experiment-specific thresholds
- pass/fail composition across multiple services

Validation scripts do not own reusable service behaviour.

## traffic.sh Owns

- high-level replay execution
- replay mode selection from framework configuration
- remote replay orchestration on the attacker node
- replay artifact collection for validations
- traffic-facing service APIs used by validations

## tcpreplay.sh Owns

- tcpreplay binary validation
- interface validation
- PCAP validation
- local tcpreplay invocation
- tcpreplay output parsing
- low-level replay verification logic

## nodes.sh Owns

- logical node naming
- node role dispatch
- node-level copy and execution abstraction

## ssh.sh Owns

- SSH transport execution
- SCP transport execution
- low-level remote connectivity checks

---

# Separation of Concerns

The framework must preserve the following separations:

- configuration is not execution
- execution is not reporting
- reporting is not validation
- transport is not orchestration
- tool adaptation is not workflow design
- node abstraction is not experiment logic

This means:

- config files contain configuration only
- validation scripts coordinate workflows only
- `traffic.sh` provides traffic services only
- `tcpreplay.sh` adapts the tcpreplay tool only
- `nodes.sh` abstracts node roles only
- `ssh.sh` transports commands and files only

---

# Rules Future Code Must Follow

All future code must follow these rules:

1. Validation scripts never call `tcpreplay.sh` directly.
2. Validation scripts never use SSH directly.
3. `traffic.sh` is the only high-level traffic service.
4. `tcpreplay.sh` is a low-level tool adapter.
5. `nodes.sh` abstracts node roles.
6. `ssh.sh` is the transport layer.
7. New replay features must enter through `traffic.sh`, not by bypassing it.
8. Low-level tool adapters must remain logging-free and reporting-free.
9. Module dependencies must always point downward in the approved architecture.
10. If a new requirement does not fit the current architecture, the architecture must be reviewed before implementation.

---

# Architectural Governance

This document is part of the repository's governing architecture.

Future milestones must follow:

- `PROJECT_GUIDE.md`
- `docs/CODEX_WORKFLOW.md`
- `docs/ARCHITECTURE.md`

If any of these documents conflict, architectural changes must be explicitly reviewed and approved before code is changed.
