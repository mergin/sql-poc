# Copilot Instructions for sql-poc

Maintainer note: Instruction files do not use a `role` field. Use Markdown for project-wide guidance here, and use frontmatter keys such as `applyTo` and `description` only in scoped `*.instructions.md` files.

## Project Purpose
This repository contains an Oracle SQL and PL/SQL proof of concept for a Pokemon-themed integrity engine built with Spec Driven Development (SSD), plus a parallel PostgreSQL migration track.

## Core Principles
- Follow SSD: update specs before or alongside implementation changes.
- Keep database behavior deterministic and auditable.
- Prefer small, focused changes over broad refactors.
- Preserve existing object names and script ordering unless explicitly requested.

## Repository Structure
- docs/funcspec.md: Functional specification and acceptance criteria.
- docs/techspec.md: Technical architecture and implementation details.
- docs/postgresql-migration-guide.md: Phased migration plan and acceptance gates.
- docs/postgresql-cutover-checklist.md: Operational cutover checklist.
- docs/postgresql-migration-status.md: Iteration status, blockers, and parity evidence.
- sql/00_drop_objects.sql: Optional cleanup script for reruns.
- sql/00_run_all.sql: End-to-end run script.
- sql/01_schema.sql: DDL definitions.
- sql/02_seed_data.sql: Seed and scenario data.
- sql/03_demo_queries.sql: Explainability and leaderboard queries.
- plsql/: Package specs and bodies.
- tests/: SQL-based validation scripts.
- pg/: PostgreSQL schema, functions, and test scripts.
- parity/: Cross-database parity reports and snapshot helper.

## SQL and PL/SQL Conventions
- Target Oracle SQL and PL/SQL syntax only.
- Use uppercase SQL keywords and consistent indentation.
- End SQL/PLSQL statements with semicolons.
- End package/spec/script blocks with slash separator when required by SQL*Plus/SQLcl.
- Prefer explicit column lists in INSERT statements.
- Add constraints and indexes in schema scripts where relevant.
- Keep comments short and meaningful.

## Package Design Guidance
- Keep package specs stable; avoid breaking signatures unless requested.
- Put reusable rule checks in internal procedures/functions.
- Keep scoring logic deterministic and capped as defined by specs.
- Return reason codes in a stable, parseable format.
- Ensure narrative generation remains explainable and concise.

## Spec and Test Requirements
- When adding or changing rules, update docs/funcspec.md and docs/techspec.md as needed.
- Add or update behavior_specs seed entries for new scenario coverage.
- Update tests/test_integrity_specs.sql to validate expected behavior.
- Maintain at least one positive and one negative scenario for major rule groups.

## Safety and Data Handling
- Do not introduce destructive commands in runtime scripts beyond the dedicated cleanup script.
- Keep cleanup logic isolated to sql/00_drop_objects.sql.
- Avoid dropping or renaming objects unexpectedly in non-cleanup scripts.

## Run and Validation Workflow
After substantive changes, validate this order:
1. sql/00_run_all.sql for full pipeline.
2. tests/test_integrity_specs.sql for assertions.
3. sql/03_demo_queries.sql for explainability outputs.

## Documentation Expectations
- Keep docs/funcspec.md and docs/techspec.md aligned with implementation.
- Update README.md script index when adding or moving files.
- Document assumptions and known gaps in docs/techspec.md.
- Keep docs/postgresql-migration-status.md updated each migration iteration.

## Preferred Change Style
- Use minimal diffs and avoid unrelated formatting churn.
- Keep naming consistent with existing files.
- If a change affects behavior, include corresponding seed/test/doc updates in the same PR.
