# Development Log

------------------------------------------------------------
Milestone Number

1

Date

2026-07-17

Objective

Complete the low-level tcpreplay library required by Validation_03 and verify it in isolation.

Files Created

- docs/DEVELOPMENT_LOG.md
- tests/tcpreplay_test.sh

Files Modified

- common/network/tcpreplay.sh
- tests/framework_test.sh

Public APIs Added

- tcpreplay_pcap_info
- tcpreplay_run
- tcpreplay_statistics
- tcpreplay_verify

Public APIs Modified

- tcpreplay_check
- tcpreplay_version
- tcpreplay_validate_interface
- tcpreplay_validate_pcap

Constants Added

- None

Constants Modified

- None

Configuration Changes

- None

Tests Added

- tests/tcpreplay_test.sh

Tests Modified

- tests/framework_test.sh

Architecture Decisions

- Kept tcpreplay as a standalone library with no source statements.
- Added internal fallback defaults so the module can be sourced independently while remaining compatible with common/constants.sh.
- Defined tcpreplay_run to accept extra tcpreplay arguments as separate parameters rather than a raw shell string to avoid eval and unsafe argument splitting.
- Limited the milestone to the replay abstraction and its isolated verification, without changing validation workflow, capture flow, or reporting flow.

Problems Found

- common/network/tcpreplay.sh documented public APIs that were not implemented.
- The existing replay module depended implicitly on shared constants but had no safe bootstrap path.
- There was no focused test coverage for replay behavior.

How They Were Solved

- Implemented the missing replay APIs and supporting internal helpers.
- Added internal fallback values for shared constants to preserve module independence.
- Added a deterministic test with mocked tcpreplay and capinfos commands.
- Updated the framework test harness to syntax-check test scripts and load the replay module.

Summary of Completed Work

- Completed the low-level tcpreplay abstraction layer.
- Added metadata extraction, replay execution, statistics parsing, and replay verification APIs.
- Added isolated replay-library test coverage.
- Created the mandatory development log and recorded this milestone.

Remaining Work

- Integrate replay prerequisites into precheck.
- Add replay-specific configuration defaults and dataset selection cleanup.
- Add replay-aware reporting and capture comparison helpers.
- Implement validation_03_tcpreplay workflow.

Next Recommended Milestone

Milestone 2: integrate tcpreplay prerequisites into configuration and precheck, including configured default PCAP selection and replay-environment validation.
------------------------------------------------------------

------------------------------------------------------------
Milestone Number

1 (Quality Review Update)

Date

2026-07-17

Objective

Review Milestone 1 for API, architecture, compatibility, error handling, and test quality; fix only real minor issues.

Files Created

- None

Files Modified

- tests/framework_test.sh
- tests/tcpreplay_test.sh

Public APIs Added

- None

Public APIs Modified

- None

Constants Added

- None

Constants Modified

- None

Configuration Changes

- None

Tests Added

- None

Tests Modified

- tests/framework_test.sh
- tests/tcpreplay_test.sh

Architecture Decisions

- Kept the replay library unchanged because the review did not find functional defects in its public API.
- Corrected the framework test harness so syntax failures propagate reliably instead of being lost in pipeline subshells.
- Extended focused replay tests only where they closed real coverage gaps around error returns.

Problems Found

- tests/framework_test.sh used `find ... | while read`, which prevents updates to `FAILED` from propagating to the parent shell.
- tests/tcpreplay_test.sh covered only successful paths and one replay verification failure path, leaving core replay error codes unverified.

How They Were Solved

- Replaced pipeline-based loops in tests/framework_test.sh with process-substitution loops.
- Added focused negative-path assertions for `tcpreplay_statistics` and `tcpreplay_run`.

Summary of Completed Work

- Completed the Milestone 1 quality review.
- Fixed the framework test harness status propagation bug.
- Improved Milestone 1 negative-path replay test coverage.

Remaining Work

- Integrate replay prerequisites into precheck.
- Add replay-specific configuration defaults and dataset selection cleanup.
- Add replay-aware reporting and capture comparison helpers.
- Implement validation_03_tcpreplay workflow.

Next Recommended Milestone

Milestone 2: integrate tcpreplay prerequisites into configuration and precheck, including configured default PCAP selection and replay-environment validation.
------------------------------------------------------------

------------------------------------------------------------
Milestone Number

2

Date

2026-07-17

Objective

Integrate replay configuration and replay-environment validation into precheck, while keeping the framework configuration-driven and backward compatible.

Files Created

- tests/precheck_test.sh

Files Modified

- config/hosts.conf
- config/experiment.conf
- common/core/precheck.sh
- docs/DEVELOPMENT_LOG.md

Public APIs Added

- configured_replay_pcap
- check_replay_configuration
- check_replay_tool
- check_replay_pcap

Public APIs Modified

- check_remote_commands
- check_dataset
- precheck

Constants Added

- None

Constants Modified

- None

Configuration Changes

- Added `NODES` array to `config/hosts.conf`
- Added `DEFAULT_PCAP_BASENAME` to `config/experiment.conf`
- Changed `DEFAULT_PCAP` to be derived from `PCAP_DIR` and `DEFAULT_PCAP_BASENAME`

Tests Added

- tests/precheck_test.sh

Tests Modified

- None

Architecture Decisions

- Moved the canonical node list into host configuration so topology-dependent iteration is configuration-driven instead of being split across scripts.
- Moved replay-PCAP selection fully into experiment configuration and removed the hardcoded dataset filename from precheck.
- Reused the replay library for local PCAP validation instead of duplicating capinfos/file validation logic inside precheck.
- Added explicit nonzero returns after `abort` paths inside new precheck replay checks so the functions remain testable and self-contained even when `abort` is overridden in tests.

Design Rationale

- Decision: store the canonical node list in `config/hosts.conf`.
  Why selected: the node order is part of environment topology, not precheck logic, and both precheck and smoke tests already depend on the same conceptual list.
  Alternatives considered: hardcode the node list in `precheck.sh`; derive it ad hoc from convenience wrappers in `nodes.sh`.
  Why rejected: hardcoding duplicates topology knowledge; deriving it in code hides a configuration concern and makes future topology changes harder to audit.
  Future effect: later milestones can iterate nodes consistently without introducing more hidden topology rules.
  Quality impact: improves maintainability and extensibility.

- Decision: derive `DEFAULT_PCAP` from `PCAP_DIR` and `DEFAULT_PCAP_BASENAME` in configuration.
  Why selected: it removes the last hardcoded replay filename from precheck while keeping the runtime-facing `DEFAULT_PCAP` variable backward compatible for existing callers such as `traffic.sh`.
  Alternatives considered: keep the filename hardcoded in precheck; store only a relative filename and let precheck resolve it.
  Why rejected: the first duplicates configuration; the second would leave existing replay callers with an ambiguous path contract.
  Future effect: Validation_03 and later experiments can rely on a single configured replay path while still allowing dataset changes in one place.
  Quality impact: improves maintainability and reliability.

- Decision: source `ssh.sh` and `tcpreplay.sh` directly from precheck.
  Why selected: precheck already orchestrates higher-level environment validation, and these modules provide the exact transport and replay-validation behavior it needs.
  Alternatives considered: duplicate remote-command and PCAP validation logic locally in precheck; rely on callers to source hidden dependencies in the correct order.
  Why rejected: duplication would split validation rules across modules; hidden source-order requirements reduce reliability and are difficult to reason about.
  Future effect: future replay-related precheck extensions can stay inside one explicit dependency chain.
  Quality impact: improves reliability and maintainability.

Problems Found

- `precheck.sh` hardcoded a dataset path and file instead of using configuration.
- `precheck.sh` relied on an undefined `NODES` array.
- `precheck.sh` used node reachability functions without sourcing `ssh.sh`.
- The first Milestone 2 test pass exposed that some new failure paths relied on `abort` exiting rather than returning a function status.

How They Were Solved

- Replaced hardcoded replay dataset values with configuration-driven replay-PCAP resolution.
- Added the canonical node list to host configuration.
- Added explicit `ssh.sh` and `tcpreplay.sh` dependencies to precheck.
- Added explicit `return 1` behavior on replay-specific abort paths and verified them with focused tests.

Summary of Completed Work

- Precheck now validates replay configuration, attacker-side replay-tool availability, and attacker access to the configured replay PCAP.
- Replay-PCAP selection is now configuration-driven.
- The node list is now centrally configured.
- Added focused Milestone 2 test coverage for replay precheck behavior.

Remaining Work

- Add replay-aware reporting and capture comparison helpers.
- Implement the `validation_03_tcpreplay.sh` workflow using the completed replay and precheck contracts.
- Integrate later evidence and analysis phases.

Next Recommended Milestone

Milestone 3: add replay-aware reporting and capture comparison helpers so Validation_03 can record replay input, replay output, and packet-count comparisons without embedding reporting logic in the validation script.
------------------------------------------------------------
------------------------------------------------------------

------------------------------------------------------------
Milestone Number

3

Date

2026-07-18

Objective

Implement the replay facade in `common/network/traffic.sh` so replay orchestration flows through the frozen architecture: Validation -> traffic.sh -> tcpreplay.sh -> nodes.sh -> ssh.sh.

Files Created

- tests/traffic_test.sh

Files Modified

- common/network/traffic.sh
- docs/Framework_API.md
- docs/DEVELOPMENT_LOG.md

Public APIs Added

- traffic_replay_statistics

Public APIs Modified

- traffic_tcpreplay
- traffic_replay
- traffic_replay_pps
- traffic_replay_mbps
- traffic_replay_loop

Constants Added

- None

Constants Modified

- None

Configuration Changes

- None

Tests Added

- tests/traffic_test.sh

Tests Modified

- None

Architecture Decisions

- Kept `traffic.sh` as a thin facade and did not move replay parsing or validation logic out of `tcpreplay.sh`.
- Reused the existing `traffic_tcpreplay` public entrypoint as the backward-compatible replay wrapper instead of introducing a new orchestration module.
- Executed `tcpreplay.sh` remotely through `attacker_exec` so the low-level adapter remains the owner of replay validation and structured replay execution.
- Stored replay artifacts locally under `STATISTICS_DIR` when available, with a fallback under `reports/traffic/` when no run directory is initialized.

Design Rationale

- Decision: make `traffic.sh` the only high-level replay facade.
  Why selected: this matches the frozen architecture and keeps validation scripts dependent on one traffic-domain service instead of on tool adapters or transport helpers.
  Alternatives considered: add a separate replay bridge module; let validations call `tcpreplay.sh` directly.
  Why rejected: a separate bridge adds a redundant layer, and direct validation-to-`tcpreplay.sh` calls violate the approved dependency direction.
  Future effect: Validation_03 and later validations can consume one stable replay service without embedding remote execution details.
  Quality impact: improves maintainability, extensibility, and architectural consistency.

- Decision: execute `tcpreplay_run` remotely by sourcing `tcpreplay.sh` on the attacker node.
  Why selected: it reuses the low-level adapter's existing interface, PCAP validation, mode handling, and error behavior without duplicating tool logic in `traffic.sh`.
  Alternatives considered: reconstruct tcpreplay command lines directly in `traffic.sh`; move command-building helpers from `tcpreplay.sh` into `traffic.sh`.
  Why rejected: direct reconstruction would duplicate business logic, and moving tool logic upward would violate the thin-facade requirement.
  Future effect: future replay-related validations inherit one consistent replay execution path and one parser/validator implementation.
  Quality impact: improves maintainability and reliability.

- Decision: keep the new public surface limited to `traffic_replay_statistics`.
  Why selected: validations need a replay-facing way to obtain structured replay statistics after a high-level replay call, but they do not yet need broader artifact-management APIs.
  Alternatives considered: add explicit public APIs for replay output path discovery or a separate replay artifact service.
  Why rejected: those APIs are not yet required and would expand the public contract prematurely.
  Future effect: later milestones can add more facade APIs only when a real validation use case requires them.
  Quality impact: improves maintainability by keeping API growth controlled.

- Decision: add uniqueness to replay artifact names with a high-resolution token.
  Why selected: multiple replay calls can happen in one shell within the same second, and second-level timestamps would collide.
  Alternatives considered: keep second-level timestamps only; overwrite a fixed replay artifact path.
  Why rejected: both alternatives risk artifact loss and nondeterministic test failures.
  Future effect: repeated replay phases in later validations will preserve separate artifacts predictably.
  Quality impact: improves reliability.

Problems Found

- `traffic.sh` executed raw `tcpreplay` command strings directly through `attacker_exec`, bypassing the completed replay adapter.
- Replay output was not preserved as a reusable local artifact.
- There was no traffic-layer API for retrieving structured replay statistics after a high-level replay call.
- A first implementation draft exposed an artifact filename collision risk when multiple replays ran in the same second.

How They Were Solved

- Reworked replay entrypoints in `traffic.sh` to delegate to `tcpreplay.sh` through remote execution on the attacker node.
- Added internal helpers for replay artifact path creation, remote execution, and artifact retrieval while keeping them private.
- Added `traffic_replay_statistics` as the minimal public replay-statistics API.
- Switched replay artifact naming to a high-resolution token so repeated replay calls generate unique files.
- Added a dedicated unit test with mocked `tcpreplay` and `capinfos` commands.

Summary of Completed Work

- Completed the high-level replay facade in `traffic.sh`.
- Preserved existing replay entrypoints while routing replay execution through the frozen module layering.
- Added replay artifact management and traffic-layer access to parsed replay statistics.
- Documented the public contract in `docs/Framework_API.md`.
- Added focused unit coverage for the traffic facade.

Remaining Work

- Implement replay-aware reporting.
- Implement capture/replay comparison logic required by Validation_03.
- Implement `validation_03_tcpreplay.sh` on top of the completed facade and precheck layers.

Next Recommended Milestone

Architectural dependency review should determine the next layer before implementation proceeds.
------------------------------------------------------------

------------------------------------------------------------
Milestone Number

4

Date

2026-07-18

Objective

Create the workflow skeleton for `validation_03_tcpreplay.sh`, including phase sequencing, lifecycle management, and robust error handling, without implementing replay verification, packet comparison, reporting, or analysis.

Files Created

- validation/validation_03_tcpreplay.sh
- tests/validation_03_tcpreplay_test.sh

Files Modified

- validation/Validation_03_tcpreplay_validation.sh
- common/network/tcpreplay.sh
- docs/DEVELOPMENT_LOG.md

Public APIs Added

- None

Public APIs Modified

- None

Constants Added

- None

Constants Modified

- None

Configuration Changes

- None

Tests Added

- tests/validation_03_tcpreplay_test.sh

Tests Modified

- None

Architecture Decisions

- Kept `validation_03_tcpreplay.sh` as a pure workflow coordinator and did not allow it to construct replay commands, create artifact paths, or perform transport operations.
- Used existing framework services only: `precheck.sh`, `traffic.sh`, `capture.sh`, and `logging.sh`.
- Added a compatibility wrapper at the existing uppercase Validation_03 path so older entrypoints continue to work while the canonical script follows repository naming conventions.
- Added an include guard to `tcpreplay.sh` because Validation_03 must source both `precheck.sh` and `traffic.sh`, and both depend on `tcpreplay.sh`.

Design Rationale

- Decision: build Validation_03 as a narrow workflow skeleton first.
  Why selected: the next dependency layer is orchestration, not analysis or reporting, and a stable lifecycle shell is needed before replay-verification logic is added.
  Alternatives considered: implement replay verification and comparison at the same time; wait until reporting is available and build the full validation in one step.
  Why rejected: that would violate the incremental milestone strategy and make it harder to isolate lifecycle defects.
  Future effect: later milestones can fill in replay verification, packet comparison, and reporting inside existing phase boundaries without restructuring the script.
  Quality impact: improves maintainability and reliability.

- Decision: keep infrastructure logic out of the validation script.
  Why selected: this preserves the frozen architecture and keeps the validation layer focused on sequencing rather than implementation details.
  Alternatives considered: build run directories directly in the validation script; invoke replay commands or SSH calls from the validation.
  Why rejected: both alternatives duplicate service-layer responsibilities and weaken separation of concerns.
  Future effect: future validations can follow the same coordinator pattern and remain easier to review.
  Quality impact: improves maintainability and extensibility.

- Decision: use explicit phase-level return propagation instead of relying only on `set -e`.
  Why selected: Bash suppresses `errexit` in some conditional contexts, including the integration-test pattern used to verify this workflow, so explicit propagation makes the failure path deterministic.
  Alternatives considered: rely only on `set -e` and `ERR` traps.
  Why rejected: that approach allowed a failed replay phase to be masked and returned success under test.
  Future effect: later phase additions can follow the same explicit error-propagation pattern.
  Quality impact: improves reliability.

- Decision: add an include guard to `tcpreplay.sh`.
  Why selected: Validation_03 must load both `precheck.sh` and `traffic.sh`, and both transitively source `tcpreplay.sh`; without a guard, the readonly constants caused immediate load failure.
  Alternatives considered: avoid sourcing one of the required services; source replay functionality in a subprocess.
  Why rejected: both alternatives would fight the frozen architecture and add brittle workarounds.
  Future effect: any script that needs both precheck and traffic services can now load them safely in one shell.
  Quality impact: improves reliability and maintainability.

Problems Found

- The existing placeholder Validation_03 file was empty and not aligned with the canonical lower-case naming convention already used by Validation_02.
- `tcpreplay.sh` could not be sourced safely more than once because it lacked an include guard.
- Initial failure handling in the workflow relied too heavily on `set -e`, which was not sufficient to guarantee nonzero returns in all calling contexts.

How They Were Solved

- Implemented the canonical lower-case Validation_03 skeleton and converted the existing uppercase file into a compatibility wrapper.
- Added the minimal include guard to `common/network/tcpreplay.sh`.
- Reworked the skeleton to use explicit phase-level return propagation and centralized cleanup.
- Added an integration-style test that verifies both the success path and the failure cleanup path with mocked services.

Summary of Completed Work

- Created the Validation_03 workflow skeleton.
- Implemented phase sequencing for initialization, precheck, capture start, replay, capture stop, deferred placeholders, and finalization.
- Added lifecycle-safe cleanup and deterministic error handling.
- Preserved backward compatibility through the existing uppercase Validation_03 entrypoint.
- Added integration coverage for the new validation workflow.

Remaining Work

- Implement replay verification.
- Implement packet comparison.
- Implement reporting.
- Implement analysis.

Next Recommended Milestone

Architectural dependency review should determine whether replay verification or capture/replay comparison is the next lower-level requirement before further Validation_03 expansion.
------------------------------------------------------------

------------------------------------------------------------
Milestone Number

5

Date

2026-07-18

Objective

Implement replay evidence collection and replay verification for `validation_03_tcpreplay.sh` while keeping Validation_03 as a pure workflow coordinator and deferring packet comparison, packet-drop calculations, reporting, and analysis.

Files Created

- None

Files Modified

- common/network/traffic.sh
- tests/traffic_test.sh
- docs/Framework_API.md
- validation/validation_03_tcpreplay.sh
- tests/validation_03_tcpreplay_test.sh
- docs/DEVELOPMENT_LOG.md

Public APIs Added

- traffic_replay_verify

Public APIs Modified

- None

Constants Added

- None

Constants Modified

- None

Configuration Changes

- None

Tests Added

- None

Tests Modified

- tests/traffic_test.sh
- tests/validation_03_tcpreplay_test.sh

Architecture Decisions

- Kept Validation_03 as a workflow coordinator and moved replay-success evaluation behind the traffic facade.
- Added the minimal high-level API `traffic_replay_verify` so validations do not need to call `tcpreplay.sh` directly.
- Preserved replay raw output artifacts where `traffic.sh` already stores them and added parsed replay statistics and replay verification artifacts through `save_statistics`.
- Updated the modified Bash files to follow the unified repository coding style.

Design Rationale

- Decision: add replay verification to `traffic.sh` instead of embedding it in Validation_03.
  Why selected: the frozen architecture requires validations to call the traffic facade, and the user explicitly required the validation to evaluate a returned PASS/FAIL result rather than implement replay verification logic itself.
  Alternatives considered: call `tcpreplay_verify` directly from Validation_03; evaluate replay statistics directly in the validation script.
  Why rejected: direct `tcpreplay.sh` calls violate the frozen layering, and in-script replay verification would make Validation_03 more than a coordinator.
  Future effect: later validations can reuse the same replay-success service without duplicating verification rules.
  Quality impact: improves maintainability, extensibility, and architectural consistency.

- Decision: keep replay verification scoped to replay statistics only.
  Why selected: this milestone is about replay-success evidence, not packet comparison or drop-rate analysis.
  Alternatives considered: compare replay results to IDS or target captures now; calculate drop-rate metrics in the same step.
  Why rejected: both alternatives belong to later milestones and would expand scope into capture comparison and analysis.
  Future effect: future milestones can add packet-comparison layers on top of the preserved replay evidence without changing the replay verification contract.
  Quality impact: improves maintainability and milestone clarity.

- Decision: preserve replay evidence through existing logging services.
  Why selected: `traffic.sh` already stores the raw replay artifact in the active run directory, and `save_statistics` provides the correct framework-owned mechanism for preserving derived replay artifacts.
  Alternatives considered: build replay artifact paths manually in the validation script; copy or move evidence with ad hoc shell commands.
  Why rejected: that would push infrastructure logic into Validation_03 and violate the repository's workflow-coordinator rule.
  Future effect: later reporting and analysis phases can consume run-directory artifacts consistently.
  Quality impact: improves maintainability and reliability.

Problems Found

- There was no high-level replay verification service in `traffic.sh`, so Validation_03 had no architecture-compliant way to evaluate replay success.
- Validation_03 could collect replay artifacts through the traffic facade, but it could not yet preserve parsed replay evidence or a structured replay verification result.

How They Were Solved

- Added `traffic_replay_verify` to the traffic facade, using replay statistics to return a structured PASS/FAIL result.
- Updated Validation_03 to collect replay statistics, persist them through `save_statistics`, call the traffic replay verification service, and persist its output as an artifact.
- Extended the traffic facade test and Validation_03 integration test to cover replay verification success and failure paths.
- Updated the API document for the new traffic facade API.

Summary of Completed Work

- Completed replay evidence collection for Validation_03.
- Added replay verification through the traffic facade.
- Preserved replay statistics and replay verification outputs in the run directory.
- Updated Validation_03 state handling to fail cleanly when replay verification returns FAIL.
- Kept packet comparison, drop-rate calculations, reporting, and analysis deferred.

Remaining Work

- Implement packet comparison between replay results and capture artifacts.
- Implement reporting.
- Implement analysis.

Next Recommended Milestone

Architectural dependency review should determine whether packet comparison or capture-evidence normalization is the next lower-level requirement before further Validation_03 expansion.
------------------------------------------------------------

Bug Fix

Date

2026-07-18

Objective

Fix `tcpreplay_statistics()` so replay statistics are parsed by semantic tcpreplay output labels instead of fixed token positions.

Files Modified

- common/network/tcpreplay.sh
- tests/tcpreplay_test.sh
- docs/DEVELOPMENT_LOG.md

Public APIs Added

- None

Public APIs Modified

- None

Configuration Changes

- None

Problems Found

- `tcpreplay_statistics()` parsed several values by raw field position, which broke against tcpreplay output variants with different spacing and token layouts.
- The broken parser produced values such as `bytes_sent=packets`, `duration_seconds=in`, and empty replay success counters even when the raw tcpreplay output contained valid numeric values.
- The existing regression test did not assert enough parsed fields to catch this class of parser failure early.

How They Were Solved

- Replaced fixed-position parsing in `tcpreplay_statistics()` with label-driven line parsing using semantic patterns for `Actual:`, `Rated:`, `Flows:`, `Successful packets:`, `Failed packets:`, and related retry lines.
- Avoided whitespace normalization and fixed token indexing in the parser.
- Strengthened replay parser regression coverage to assert bytes, duration, rated values, flow counts, and success/failure counters.
- Updated the modified Bash files to follow the repository coding style incrementally.

Design Rationale

- Decision: parse tcpreplay output by line labels and associated numeric values.
  Why selected: label-driven parsing is robust across spacing differences and tcpreplay output variations, while fixed field positions are not.
  Alternatives considered: keep using `awk` field numbers; normalize whitespace first and then rely on token positions.
  Why rejected: both alternatives are brittle and were the direct cause of the bug.
  Future effect: replay statistics should remain stable across tcpreplay versions that preserve line labels but vary spacing or wording details.
  Quality impact: improves reliability and maintainability.

Regression Tests Run

- `bash -n common/network/tcpreplay.sh tests/tcpreplay_test.sh tests/traffic_test.sh tests/validation_03_tcpreplay_test.sh`
- `bash tests/tcpreplay_test.sh`
- `bash tests/traffic_test.sh`
- `bash tests/validation_03_tcpreplay_test.sh`
------------------------------------------------------------

Bug Fix Follow-up

Date

2026-07-18

Objective

Fix the remaining `tcpreplay_statistics()` parser failures for labeled lines with leading whitespace, including replay counters and flow-packet fields.

Files Modified

- common/network/tcpreplay.sh
- tests/tcpreplay_test.sh
- docs/DEVELOPMENT_LOG.md

Problems Found

- The first parser fix still matched several labeled lines only when the label started at column 1.
- Integration output with leading indentation still left these fields empty: `successful_packets`, `failed_packets`, `truncated_packets`, `retried_enobufs`, `retried_eagain`, and `flow_packets`.

How They Were Solved

- Updated `tcpreplay_statistics()` to evaluate each line through a left-trimmed view before matching semantic labels.
- Kept numeric extraction label-driven and avoided fixed token positions.
- Extended the parser regression fixture so the affected labels include leading whitespace.

Regression Tests Run

- `bash -n common/network/tcpreplay.sh tests/tcpreplay_test.sh tests/traffic_test.sh tests/validation_03_tcpreplay_test.sh`
- `bash tests/tcpreplay_test.sh`
- `bash tests/traffic_test.sh`
- `bash tests/validation_03_tcpreplay_test.sh`
------------------------------------------------------------

Bug Fix

Date

2026-07-18

Objective

Fix the shutdown/finalization bug caused by broad process termination in `traffic_stop()`.

Files Modified

- common/network/traffic.sh
- tests/traffic_test.sh
- docs/DEVELOPMENT_LOG.md

Problems Found

- `traffic_stop()` used `pkill -f`, which matches the full command line.
- During cleanup, the shutdown command itself contained the string `tcpreplay`, so `pkill -f tcpreplay` could terminate the shell executing the cleanup command.
- This caused Validation_03 to terminate immediately after entering cleanup, even though replay verification had already completed successfully.

How They Were Solved

- Replaced broad `pkill -f` matching in `traffic_stop()` with exact-name matching using `pkill -x` for the current workflow.
- Added regression coverage that asserts shutdown uses `pkill -x` and no longer uses `pkill -f`.
- Updated the modified Bash files to follow the repository coding style incrementally.

Design Rationale

- Decision: use exact-name matching in `traffic_stop()`.
  Why selected: it is sufficient for the current framework workflow and avoids matching the shell command line that happens to contain `tcpreplay` or `ping`.
  Alternatives considered: keep `pkill -f`; add PID tracking for replay processes.
  Why rejected: `pkill -f` was the direct cause of the bug, and PID tracking would be a larger architectural change outside the approved bug-fix scope.
  Future effect: the cleanup path is now safer without changing workflow or APIs.
  Quality impact: improves reliability.

Regression Tests Run

- `bash -n common/network/traffic.sh tests/traffic_test.sh tests/validation_03_tcpreplay_test.sh`
- `bash tests/traffic_test.sh`
- `bash tests/validation_03_tcpreplay_test.sh`
