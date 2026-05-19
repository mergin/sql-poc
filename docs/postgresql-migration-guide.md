# PostgreSQL Migration Guide

## Purpose

This guide defines a full, low-risk path to migrate the Pokemon Gym League Integrity Engine from Oracle SQL and PL/SQL to pure PostgreSQL, while keeping the current Oracle code available until cutover is complete.

## Current Iteration Status (2026-05-19)

- Branch: migration-postgresql
- Execution state: Blocked in current shell context
- Blocker: Oracle and PostgreSQL CLI tools are not currently available on PATH

Immediate unblock checks:

```bash
command -v sqlplus || command -v sql
command -v psql
```

## Scope and Strategy

### In Scope

- Schema migration from Oracle objects to PostgreSQL objects.
- Data and seed scenario migration.
- Rule engine and spec-runner migration from PL/SQL to PL/pgSQL.
- Test suite migration and parity validation.
- Operational cutover and rollback planning.

### Out of Scope

- Application-layer refactors not required for database migration.
- Performance tuning beyond migration-level acceptance criteria.
- Functional redesign of rules.

### Migration Strategy

Use a phased, parallel-track migration:

1. Keep Oracle and PostgreSQL side by side.
2. Reach behavior parity with repeatable metrics.
3. Cut over only when acceptance criteria are met.
4. Keep Oracle rollback-ready for a controlled period.

## Current and Target Architecture

- Current system of record: Oracle schema and PL/SQL packages.
- Parallel migration track: pg folder with PostgreSQL SQL and PL/pgSQL scripts.
- Target system of record: PostgreSQL only.

## Repository Mapping

### Oracle Track

- sql/00_run_all.sql
- sql/01_schema.sql
- sql/02_seed_data.sql
- sql/03_demo_queries.sql
- plsql/integrity_engine_pkg.pks
- plsql/integrity_engine_pkg.pkb
- plsql/spec_runner_pkg.pks
- plsql/spec_runner_pkg.pkb
- tests/test_integrity_specs.sql
- tests/test_integrity_extended.sql
- tests/test_pipeline_replay.sql

### PostgreSQL Track

- pg/sql/00_run_all.sql
- pg/sql/01_schema.sql
- pg/sql/02_seed_data.sql
- pg/sql/03_demo_queries.sql
- pg/plpgsql/integrity_engine.sql
- pg/plpgsql/spec_runner.sql
- pg/tests/test_integrity_specs.sql
- pg/tests/test_integrity_extended.sql
- pg/tests/test_pipeline_replay.sql

### Parity Tooling

- parity/oracle_parity_report.sql
- parity/postgres_parity_report.sql
- parity/run_parity_snapshots.sh

## SQL and PL Mapping Reference

- NUMBER -> INTEGER or NUMERIC.
- VARCHAR2 -> VARCHAR.
- CLOB -> TEXT.
- SYSTIMESTAMP -> now().
- NVL -> COALESCE.
- LISTAGG -> string_agg.
- DBMS_OUTPUT.PUT_LINE -> RAISE NOTICE.
- RAISE_APPLICATION_ERROR -> RAISE EXCEPTION.
- Oracle package routines -> PostgreSQL schema-level functions.
- SQL*Plus script includes and directives -> psql includes and ON_ERROR_STOP.

## Migration Phases

## Phase 0: Baseline Freeze and Readiness

1. Freeze Oracle behavior contracts in functional and technical specs.
2. Confirm rule IDs, thresholds, and output formatting rules are versioned.
3. Capture Oracle baseline parity snapshot after a green Oracle run.

Deliverables:

- Stable Oracle baseline outputs.
- Initial parity snapshot files.

## Phase 1: Build PostgreSQL Shadow Track

1. Create PostgreSQL schema equivalent.
2. Port seed data and behavior specs.
3. Port integrity engine logic to PL/pgSQL.
4. Port spec runner contract checks.
5. Port core and extended tests.

Deliverables:

- Green PostgreSQL pipeline runs.
- Equivalent logical structures in pg track.

## Phase 2: Behavior Parity Hardening

1. Run Oracle and PostgreSQL pipelines on synchronized seed data.
2. Generate parity snapshots from both systems.
3. Compare global totals, reason distributions, trainer distributions, and run status.
4. Triage and fix gaps until parity is acceptable.

Acceptance target:

- No unexplained parity gaps in core metrics.
- Any known differences documented and approved.

## Phase 3: Integration Migration

1. Migrate all consumers to PostgreSQL connection and SQL dialect.
2. Remove Oracle-specific client assumptions from runbooks and automation.
3. Validate end-to-end workflows against PostgreSQL only.

Deliverables:

- PostgreSQL-connected integrations.
- Updated operational scripts and deployment jobs.

## Phase 4: Cutover Preparation

1. Define cutover window and approval gates.
2. Perform dry-run cutover in a staging-like environment.
3. Validate pipeline replay and parity in target topology.
4. Pre-stage rollback artifacts and procedures.

Go/No-Go criteria:

- Green test suites and parity checks.
- Observability dashboards and alerts active.
- Rollback rehearsed and verified.

## Phase 5: Production Cutover

1. Freeze Oracle writes.
2. Run final Oracle snapshot and PostgreSQL warm-up checks.
3. Switch traffic and jobs to PostgreSQL.
4. Execute smoke tests and critical query checks.

Immediate checks:

- Pipeline success.
- Alert generation continuity.
- Spec-runner health.
- No critical parity drift.

## Phase 6: Stabilization and Oracle Retirement

1. Monitor for a defined stabilization period.
2. Keep rollback path available until exit criteria are met.
3. Retire Oracle runtime dependencies only after sign-off.
4. Archive Oracle scripts and historical references as needed.

## Test and Validation Plan

1. Core functional tests in both tracks.
2. Extended tests for boundary, replay, malformed specs, and negative cases.
3. Pipeline replay tests for rerun safety.
4. Parity snapshots compared every migration iteration.

Minimum acceptance for pure PostgreSQL cutover:

- PostgreSQL pipeline green.
- PostgreSQL replay tests green.
- Parity report approved.
- Integration tests green on PostgreSQL connections.

## Data Migration Considerations

1. Keep seed contracts synchronized between tracks.
2. For production migration, use deterministic export/import with validation counts.
3. Validate row counts and key business aggregates per table group.
4. Validate referential integrity and status distributions post-load.

## Risk Register and Mitigations

- Risk: SQL dialect edge cases create hidden behavior drift.
  - Mitigation: parity reports plus targeted rule-level assertions.

- Risk: Performance regressions in PostgreSQL plans.
  - Mitigation: index review and query plan analysis after parity.

- Risk: JSON behavior differences across engines.
  - Mitigation: explicit contract tests for malformed and missing fields.

- Risk: Operational gaps during cutover.
  - Mitigation: dry runs, checklist gates, and rollback rehearsal.

## Rollback Plan

1. Keep Oracle deployable and data-consistent during stabilization.
2. If cutover fails critical checks, route traffic back to Oracle.
3. Restore pre-cutover scheduler and connection configuration.
4. Record incident details and parity deltas before next attempt.

## Ownership and Governance

- Product Owner: approves functional parity and go/no-go.
- Data Engineer: owns schema/data migration and pipeline ops.
- PL/SQL and PostgreSQL Engineer: owns routine parity and runtime behavior.
- QA: owns cross-track test execution and evidence.

## Recommended Working Cadence

1. Implement one rule-group parity change at a time.
2. Run both pipelines.
3. Generate snapshots.
4. Resolve deltas.
5. Commit with parity evidence.

## Completion Criteria for Pure PostgreSQL

All of the following must be true:

1. PostgreSQL is the only active runtime database for this PoC.
2. All tests run green on PostgreSQL.
3. Parity evidence for latest release is archived.
4. Oracle runtime procedures are retired or archived with explicit sign-off.

## Companion Runbooks

- docs/postgresql-cutover-checklist.md
- docs/postgresql-migration-status.md
