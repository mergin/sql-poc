# PostgreSQL Migration Status

## Purpose

Track progress and readiness for migration from Oracle to pure PostgreSQL.
Update this document every migration iteration.

## Snapshot

- Last updated: 2026-05-19
- Branch: migration-postgresql
- Overall status: Blocked
- Migration owner: TBD

## Phase Tracker

Phase 0 - Baseline Freeze

- Status: In Progress
- Owner: TBD
- Evidence: docs baseline ready in docs/postgresql-migration-guide.md and docs/postgresql-cutover-checklist.md
- Notes: Freeze existing Oracle baseline behavior and retain snapshots for parity comparison.

Phase 1 - PostgreSQL Shadow Track

- Status: Blocked
- Owner: TBD
- Evidence: pg mirror stack present under pg/sql, pg/plpgsql, and pg/tests; toolchain check on 2026-05-19 reported no sqlplus, sql, or psql on PATH in current shell.
- Notes: Waiting for executable DB client and valid Oracle/PostgreSQL connection strings in this shell before running pipelines and parity snapshots.

Phase 2 - Behavior Parity

- Status: Not Started
- Owner:
- Evidence:
- Notes:

Phase 3 - Integration Migration

- Status: Not Started
- Owner:
- Evidence:
- Notes:

Phase 4 - Cutover Preparation

- Status: Not Started
- Owner:
- Evidence:
- Notes:

Phase 5 - Production Cutover

- Status: Not Started
- Owner:
- Evidence:
- Notes:

Phase 6 - Stabilization and Retirement

- Status: Not Started
- Owner:
- Evidence:
- Notes:

## Current Parity Summary

- Oracle pipeline status: Pending run on this branch
- PostgreSQL pipeline status: Pending run on this branch
- Latest Oracle snapshot file: Pending
- Latest PostgreSQL snapshot file: Pending
- Parity result: Blocked until both pipelines and snapshots run

## Open Parity Deltas

List only unresolved differences.

- Area:
- Oracle result:
- PostgreSQL result:
- Severity:
- Owner:
- ETA:

## Risks and Blockers

- Item: Cannot run Oracle or PostgreSQL pipeline from current shell context.
- Type: Environment and access
- Severity: High
- Owner: TBD
- Mitigation: Ensure sqlplus or SQLcl and psql are installed on PATH, then provide or export Oracle and PostgreSQL connection strings; re-run toolchain check with command -v sqlplus and command -v psql.
- Target date: 2026-05-20

## Decision Log

- Date:
- Decision:
- Owner:
- Rationale:

- Date: 2026-05-19
- Decision: Mark migration execution as blocked until DB runtime prerequisites are available.
- Owner: TBD
- Rationale: No executable Oracle or PostgreSQL client and no visible connection settings in current shell session.

## Cutover Readiness Checklist

- [ ] PostgreSQL core tests green
- [ ] PostgreSQL extended tests green
- [ ] PostgreSQL replay test green
- [ ] Parity report approved
- [ ] Cutover checklist reviewed
- [ ] Rollback validated

## Next Actions

1. Validate toolchain: command -v sqlplus or command -v sql and command -v psql.
2. Provide connection strings and run Oracle and PostgreSQL pipelines plus tests.
3. Run parity/run_parity_snapshots.sh and update parity summary and open deltas.
