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

Requirements:

- Oracle SQL*Plus or SQLcl installed and on PATH.
- A valid Oracle connection string.
- Oracle Database version with support for the JSON functions used by the spec runner.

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
- docs/feature-roadmap.md: Prioritized feature roadmap with SSD and test impact mapping.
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

## Notes

- Scripts target Oracle SQL and PL/SQL.
- The cleanup script is safe to rerun and ignores drop errors.
- JSON behavior specs are evaluated by spec_runner_pkg.run_suite.
- The spec runner relies on Oracle JSON functionality; older database versions may require adaptation.
