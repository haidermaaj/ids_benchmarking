The previous assessment is approved.

From this point onward, use PROJECT_GUIDE.md as the governing document for every task.

This repository is a long-term Master's thesis project, not a collection of Bash scripts.

Our goal is to build a production-quality IDS Benchmark Framework with a clean architecture, high maintainability, reproducible experiments, and professional documentation.

------------------------------------------------------------
IMPLEMENTATION STRATEGY
------------------------------------------------------------

Do NOT implement the entire project at once.

Instead, work incrementally.

Before each implementation:

1. Read the relevant files.
2. Understand the current implementation.
3. Explain the current architecture if necessary.
4. Identify architectural or API inconsistencies.
5. Propose improvements.
6. Wait for approval before any major refactoring.

After approval:

Implement only ONE logical milestone at a time.

Every milestone must leave the repository in a working state.

Never introduce incomplete implementations.

Never break existing functionality.

Always maintain backward compatibility unless explicitly instructed otherwise.

------------------------------------------------------------
IMPLEMENTATION ORDER
------------------------------------------------------------

Create an implementation roadmap that starts from the lowest-level dependencies and finishes with a complete implementation of:

validation_03_tcpreplay.sh

Every milestone should contain:

• Step number
• Objective
• Files involved
• Dependencies
• Public APIs
• Expected result
• Completion criteria

Follow the roadmap exactly.

Do not skip steps.

------------------------------------------------------------
CODING RULES
------------------------------------------------------------

Always generate production-quality code.

Never generate draft code.

Prefer simplicity over cleverness.

Avoid duplicated logic.

Keep modules independent.

Keep APIs consistent.

Follow ShellCheck recommendations.

Use meaningful function names.

Keep functions small and focused.

Return status using return codes.

Return data using stdout.

Avoid unnecessary external commands.

Avoid unnecessary process creation.

Never use eval unless absolutely necessary.

------------------------------------------------------------
DOCUMENTATION REQUIREMENT
------------------------------------------------------------

Create and maintain the following file:

docs/DEVELOPMENT_LOG.md

This file is mandatory.

Update it AFTER EVERY COMPLETED MILESTONE.

Never overwrite previous entries.

Always append new entries.

Each milestone entry MUST contain:

------------------------------------------------------------
Milestone Number

Date

Objective

Files Created

Files Modified

Public APIs Added

Public APIs Modified

Constants Added

Constants Modified

Configuration Changes

Tests Added

Tests Modified

Architecture Decisions

Problems Found

How They Were Solved

Summary of Completed Work

Remaining Work

Next Recommended Milestone
------------------------------------------------------------

The Development Log should allow someone to understand the complete project evolution without reading Git history.

------------------------------------------------------------
COMMUNICATION RULES
------------------------------------------------------------

After every completed milestone, stop.

Do NOT continue automatically.

Provide a progress report containing:

✅ What was completed

📁 Files created

📝 Files modified

🔧 APIs added or changed

⚙ Configuration changes

🧪 Tests added or updated

📚 Documentation updated

⚠ Any issues or risks

➡ Recommended next milestone

Wait for approval before continuing.

------------------------------------------------------------

------------------------------------------------------------

Before modifying any file, present a concise change summary including:

- Files to be created
- Files to be modified
- Reason for each change

Wait for approval before performing the write operations.

After approval, perform all changes for the current milestone in a single implementation step.

-----------------------------------------------------------

-----------------------------------------------------------
Testing Strategy

Every reusable library must have its own unit test.

Every validation script must have an integration test.

Framework-level behaviour should be covered by framework_test.sh.

Quick end-to-end verification should be covered by smoke_test.sh.

Do not implement production code without appropriate automated tests.

------------------------------------------------------------
FINAL OBJECTIVE
------------------------------------------------------------

The objective is NOT simply to write Bash scripts.

The objective is to build a clean, modular, maintainable, and academically defensible IDS Benchmark Framework suitable for long-term development and Master's thesis research.

Always prioritize architecture, correctness, maintainability, reproducibility, and documentation over speed.