# PostgreSQL Cutover Checklist

## Purpose

Use this checklist during final migration cutover from Oracle to PostgreSQL.
It is designed for real-time execution and explicit go/no-go decisions.

## Ownership

- Cutover Lead:
- Product Owner:
- Data Engineer:
- QA Lead:
- On-call Engineer:

## Window Details

- Planned cutover date:
- Planned start time:
- Planned end time:
- Maintenance window approved: Yes or No
- Stakeholders notified: Yes or No

## Environment Preflight

Complete these checks in the shell used for cutover operations.

- [ ] Oracle client available: command -v sqlplus or command -v sql
- [ ] PostgreSQL client available: command -v psql
- [ ] Oracle connection string validated
- [ ] PostgreSQL connection string validated

## Pre-Cutover Gate

Mark each item as complete before the cutover begins.

- [ ] PostgreSQL pipeline green: pg/sql/00_run_all.sql
- [ ] PostgreSQL replay test green: pg/tests/test_pipeline_replay.sql
- [ ] Oracle baseline pipeline green: sql/00_run_all.sql
- [ ] Latest parity snapshots generated and reviewed
- [ ] No unresolved critical parity deltas
- [ ] Rollback runbook reviewed by all owners
- [ ] Monitoring dashboards and alerts verified
- [ ] Access and credentials validated for all operators

## Cutover Execution Steps

1. Freeze Oracle writes.
2. Confirm no active jobs writing to Oracle schema.
3. Run final Oracle parity snapshot.
4. Run PostgreSQL warm-up checks.
5. Switch application and job connections to PostgreSQL.
6. Run PostgreSQL smoke tests.
7. Verify alert generation and spec-runner behavior.
8. Confirm downstream consumers are healthy.

## Live Verification Checklist

- [ ] PostgreSQL run_batch executes successfully.
- [ ] PostgreSQL run_suite executes successfully.
- [ ] Alerts are generated as expected.
- [ ] Demo queries return expected shape.
- [ ] No critical errors in logs or metrics.
- [ ] End-user critical path validated.

## Go or No-Go Decision

- Decision time:
- Decision: GO or NO-GO
- Approved by:
- Notes:

## Immediate Rollback Triggers

If any trigger is met, execute rollback without delay.

- Critical data integrity mismatch
- Sustained alert generation failure
- Blocking integration failures
- Inability to stabilize within agreed SLO

## Rollback Steps

1. Route traffic and jobs back to Oracle.
2. Restore pre-cutover connection configuration.
3. Validate Oracle health with smoke checks.
4. Notify stakeholders of rollback completion.
5. Record issue summary and evidence for next cutover attempt.

## Post-Cutover (First 24h)

- [ ] Hourly parity spot checks completed
- [ ] Incident channel monitored
- [ ] No unresolved Sev-1 or Sev-2 issues
- [ ] Product owner confirms functional stability

## Post-Cutover Sign-off

- Sign-off date:
- Sign-off owners:
- Notes:
