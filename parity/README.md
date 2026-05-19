# Parity Report Guide

Use these scripts to compare Oracle and PostgreSQL behavior during migration.

## Prerequisites

- Oracle client available on PATH: sqlplus or SQLcl sql
- PostgreSQL client available on PATH: psql
- Valid Oracle and PostgreSQL connection strings

Preflight checks:

```bash
command -v sqlplus || command -v sql
command -v psql
```

## Fast Path

Run both parity reports and generate timestamped snapshots automatically:

```bash
./parity/run_parity_snapshots.sh \
  "oracle_user/oracle_password@host:port/service" \
  "postgresql://pg_user:pg_password@host:5432/dbname"
```

Snapshot files are written to parity/snapshots.

## 1) Run both pipelines

- Oracle: sql/00_run_all.sql
- PostgreSQL: pg/sql/00_run_all.sql

## 2) Generate parity snapshots manually

- Oracle snapshot:
  sqlplus user/password@db @parity/oracle_parity_report.sql > parity/oracle_snapshot.txt

- PostgreSQL snapshot:
  psql "postgresql://user:password@host:5432/dbname" -f parity/postgres_parity_report.sql > parity/postgres_snapshot.txt

## 3) Compare results

Use your diff tool of choice and review these areas first:

- Global metrics: total alerts, average and max score, run count, spec pass and fail count.
- Reason distribution: per reason_codes frequency.
- Trainer distribution: per trainer alert count and score profile.
- Latest run status: run health and processed and alert counts.

## Notes

- Some differences may be expected while PostgreSQL migration is still in progress.
- Keep seed data synchronized before interpreting parity gaps as logic regressions.
