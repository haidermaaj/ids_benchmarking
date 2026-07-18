# PROJECT_GUIDE.md

# IDS Benchmark Framework

## Purpose

This repository contains the source code for a production-quality IDS Benchmark Framework developed as part of a Master's thesis.

The framework automates benchmarking experiments for Suricata and Snort 3 under a controlled virtual environment and produces reliable, repeatable, and reproducible results.

The objective is not only to build software, but to build a research-quality benchmarking framework.

---

## Project Goal

The framework must:

- Automate IDS benchmarking experiments.
- Produce consistent and reproducible results.
- Be modular, maintainable, and easy to extend.
- Follow good software engineering practices.
- Support long-term development.

---

## Development Philosophy

Quality is more important than speed.

Do not generate quick fixes or draft-quality code.

Every change should improve the overall quality of the project.

Prefer simplicity over complexity.

---

## Architecture Principles

The project is modular.

Each module should have a single responsibility.

Keep configuration, execution, logging, reporting, validation, and utilities separated.

Avoid unnecessary dependencies between modules.

The governing module boundaries, dependency rules, and layered architecture are defined in:

- `docs/ARCHITECTURE.md`

---

## Before Writing Code

Always:

- Understand the existing implementation.
- Read the related files.
- Preserve the current architecture unless a better design is clearly justified.
- Explain important architectural improvements before implementing them.
- Wait for approval before major refactoring.

---

## Coding Rules

Write production-quality code.

Keep functions small and focused.

Avoid duplicated logic.

Use meaningful function names.

Keep APIs consistent.

Maintain backward compatibility unless instructed otherwise.

Write code that is easy to read and maintain.

---

## Bash Guidelines

Follow ShellCheck recommendations.

Quote variables correctly.

Avoid unnecessary external commands.

Avoid unnecessary process creation.

Do not use eval unless absolutely necessary.

Return status using return codes.

Return data using stdout.

---

## When Reviewing Code

Do not immediately rewrite code.

First review:

- Architecture
- API consistency
- Maintainability
- Performance
- Security
- Readability

If the current implementation is already good, keep it.

Do not refactor simply for style.

---

## Communication Style

When proposing changes:

1. Explain the problem.
2. Explain why it should change.
3. Explain the proposed solution.
4. Wait for approval if the change is significant.
5. Then implement it.

-----

From now on, every Bash file in this repository must follow a unified coding style.

Requirements:

- Standard file header.
- Standard section separators.
- Function documentation blocks.
- Consistent spacing.
- Consistent comment formatting.
- Public APIs clearly separated from internal helpers.
- Compatibility layer isolated.
- Main entry point at the end (for executable scripts).
- Library files must end with an explicit "End of Library" comment.

This is a repository-wide coding standard.

Apply this style to every new or modified .sh file.
Do not perform formatting-only refactoring on unrelated files.
Apply the style incrementally whenever a file is modified.



----

## Final Principle

Always remember:

This project is a long-term Master's research project.

The goal is to build a reliable, maintainable, and professional benchmarking framework—not simply to generate code.
