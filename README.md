# SQL PoC: Pokemon Gym League Integrity Engine

## Quick Start

Run the full pipeline in SQL*Plus or SQLcl from repository root:

```sql
sqlplus user/password@db @sql/00_run_all.sql
```

If you want a launcher that chooses SQL*Plus or SQLcl automatically, use:

```bash
./run_pipeline.sh user/password@host:port/service
```

Run the PostgreSQL shadow pipeline with psql:

```bash
psql "postgresql://user:password@host:5432/dbname" -f pg/sql/00_run_all.sql
```

Requirements:

- Oracle SQL*Plus or SQLcl installed and on PATH.
- A valid Oracle connection string.
- Oracle Database version with support for the JSON functions used by the spec runner.
- PostgreSQL 13+ and psql for the parallel pg track.

## Migration Status

Current branch migration status is tracked in docs/postgresql-migration-status.md.

As of 2026-05-19, execution is blocked in this shell context until Oracle and PostgreSQL CLI tools are available on PATH and connection strings are provided.

Preflight checks:

```bash
command -v sqlplus || command -v sql
command -v psql
```

The pipeline does this in order:

1. Optional cleanup of PoC objects.
2. Schema creation.
3. Seed data load.
4. PL/SQL package compilation.
5. Test execution.
6. Demo leaderboard and explainability queries.

## Script Index

- docs/funcspec.md: Functional specification (SSD behavior and requirements).
- docs/techspec.md: Technical specification (architecture and implementation details).
- docs/postgresql-migration-guide.md: Full guide to migrate from Oracle to pure PostgreSQL.
- docs/postgresql-cutover-checklist.md: Execution checklist for final PostgreSQL cutover.
- docs/postgresql-migration-status.md: Ongoing migration phase and parity status tracker.
- sql/00_run_all.sql: End-to-end execution entrypoint.
- sql/00_drop_objects.sql: Optional rerun cleanup script.
- sql/01_schema.sql: DDL for all core tables.
- sql/02_seed_data.sql: Seed data and behavior specs.
- sql/03_demo_queries.sql: Analyst and explainability outputs.
- plsql/integrity_engine_pkg.pks: Integrity engine package spec.
- plsql/integrity_engine_pkg.pkb: Integrity engine package body.
- plsql/spec_runner_pkg.pks: Spec runner package spec.
- plsql/spec_runner_pkg.pkb: Spec runner package body.
- tests/test_integrity_specs.sql: Batch + scenario validation script.
- tests/test_integrity_extended.sql: Boundary, replay, and malformed-spec checks.
- tests/test_pipeline_replay.sql: Full pipeline replay and cleanup regression check.
- run_pipeline.sh: Optional local launcher for SQL*Plus or SQLcl.
- pg/sql/00_run_all.sql: PostgreSQL end-to-end execution entrypoint.
- pg/sql/00_drop_objects.sql: PostgreSQL rerun cleanup script.
- pg/sql/01_schema.sql: PostgreSQL DDL shadow schema.
- pg/sql/02_seed_data.sql: PostgreSQL seed and behavior spec data.
- pg/sql/03_demo_queries.sql: PostgreSQL explainability queries.
- pg/plpgsql/integrity_engine.sql: PostgreSQL rule engine functions.
- pg/plpgsql/spec_runner.sql: PostgreSQL behavior spec runner.
- pg/tests/test_integrity_specs.sql: PostgreSQL core validation checks.
- pg/tests/test_integrity_extended.sql: PostgreSQL replay and malformed-spec checks.
- pg/tests/test_pipeline_replay.sql: PostgreSQL full pipeline replay checks.
- parity/oracle_parity_report.sql: Oracle parity snapshot metrics.
- parity/postgres_parity_report.sql: PostgreSQL parity snapshot metrics.
- parity/run_parity_snapshots.sh: One-command parity snapshot generator.
- parity/README.md: How to generate and compare parity snapshots.

## Notes

- Scripts target Oracle SQL and PL/SQL.
- The cleanup script is safe to rerun and ignores drop errors.
- JSON behavior specs are evaluated by spec_runner_pkg.run_suite.
- The spec runner relies on Oracle JSON functionality; older database versions may require adaptation.
- Follow docs/postgresql-migration-guide.md for phased migration, parity gates, and cutover.
- PostgreSQL migration scripts live under pg and do not modify Oracle objects or files.
