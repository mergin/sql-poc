# Technical Specification

## Project

Pokemon Gym League Integrity Engine PoC

## Version

- Version: 0.2
- Date: 2026-05-19
- Status: Draft

## Current Execution Status

- Branch: migration-postgresql
- Status: Blocked in current shell session until Oracle and PostgreSQL client tools are available on PATH and connection strings are provided.
- Runtime preflight:
  - command -v sqlplus or command -v sql
  - command -v psql

## 1. Objective

Define the technical architecture and implementation details for the SSD-based SQL and PL/SQL PoC that evaluates gym battle integrity and produces explainable alerts.

## 2. Technology Stack

- Database: Oracle Database (SQL and PL/SQL)
- Database (parallel migration): PostgreSQL with PL/pgSQL
- Execution client: SQL*Plus or SQLcl
- Execution client (parallel migration): psql
- Scripting: SQL scripts under sql, package code under plsql, checks under tests

## 3. Repository Layout

- docs/funcspec.md: Functional specification (business behavior)
- docs/techspec.md: Technical implementation specification
- sql/00_drop_objects.sql: Optional cleanup for reruns
- sql/00_run_all.sql: End-to-end pipeline runner
- sql/01_schema.sql: Core DDL
- sql/02_seed_data.sql: Seed and scenario data
- sql/03_demo_queries.sql: Explainability and leaderboard output
- plsql/integrity_engine_pkg.pks|pkb: Rule evaluation engine
- plsql/spec_runner_pkg.pks|pkb: JSON behavior spec execution harness
- tests/test_integrity_specs.sql: Pipeline verification checks
- pg/sql/00_run_all.sql: PostgreSQL pipeline runner
- pg/sql/01_schema.sql: PostgreSQL schema
- pg/sql/02_seed_data.sql: PostgreSQL seed and behavior data
- pg/sql/03_demo_queries.sql: PostgreSQL explainability queries
- pg/plpgsql/integrity_engine.sql: PostgreSQL rule engine functions
- pg/plpgsql/spec_runner.sql: PostgreSQL spec-runner functions
- pg/tests/test_integrity_specs.sql: PostgreSQL core checks
- pg/tests/test_integrity_extended.sql: PostgreSQL extended checks
- pg/tests/test_pipeline_replay.sql: PostgreSQL replay checks
- parity/: Cross-database parity snapshot scripts and helper

## 4. Data Model

### 4.1 Core Entities

- trainers, pokemon_species, trainer_rosters
- moves, legal_movesets, items
- battles, battle_events, league_ranks
- integrity_rules, integrity_run_log, integrity_alerts
- behavior_specs, spec_results

### 4.2 Indexing

- idx_battles_trainer_ts on battles(trainer_id, battle_ts)
- idx_events_battle_ts on battle_events(battle_id, event_ts)
- idx_alerts_run on integrity_alerts(run_id)

## 5. Engine Design

### 5.1 Package

`integrity_engine_pkg`

### 5.2 Public API

- run_batch(p_from_ts, p_to_ts, p_rule_version, p_run_id out)
- score_battle(p_battle_id, p_rule_version)
- reason_codes(p_battle_id, p_rule_version)
- build_narrative(p_battle_id, p_trainer_id, p_score, p_reasons)
- persist_alert(...)

### 5.3 Rule Evaluation

Internal procedure: evaluate_rules(...)

Current rules:

- R1 Impossible Moveset
- R2 Win Streak Spike
- R3 Team Clone Pattern
- R4 Item Abuse Burst
- R5 Region Jump Improbability
- R6 Repeated Mirror Match Pattern

### 5.4 Scoring

- Weighted additive scoring with cap at 100.
- Reason codes are assembled from triggered rules.
- Alerts are persisted only when score > 0.

### 5.5 Narrative

Narrative template includes trainer name, battle id, tier, location, score, reasons, and result.

## 6. Spec Runner Design

### 6.1 Package

`spec_runner_pkg`

### 6.2 Behavior Contract

Reads `behavior_specs` JSON:

- given_json: trainer_id and optional battle_id
- then_json: expect_alert, min_score, expected_reason

Writes execution results to `spec_results` with status PASS/FAIL and detail text.

## 7. End-to-End Flow

1. Optional cleanup: drop PoC objects.
2. Create schema objects.
3. Seed sample data and behavior specs.
4. Compile package specs and bodies.
5. Execute tests and scenario suite.
6. Run demo queries for explainability output.

PostgreSQL shadow flow:

1. Optional cleanup in pg/sql/00_drop_objects.sql.
2. Create PostgreSQL schema in pg/sql/01_schema.sql.
3. Seed PostgreSQL data in pg/sql/02_seed_data.sql.
4. Create PL/pgSQL functions in pg/plpgsql/*.sql.
5. Execute PostgreSQL tests in pg/tests/*.sql.
6. Run PostgreSQL demo queries in pg/sql/03_demo_queries.sql.

## 8. Testing Strategy

- Script-level test in tests/test_integrity_specs.sql.
- Extended checks in tests/test_integrity_extended.sql cover replay determinism, rule boundaries, and malformed spec handling.
  - It also covers normal-play no-alert behavior, empty-window batch runs, and constraint rejection cases.
- Full pipeline replay check in tests/test_pipeline_replay.sql runs the entire SQL*Plus flow twice to validate cleanup and rebuild behavior.
- Assertions:
  - At least one alert is created in seeded run.
  - Behavior suite executes and at least one spec passes.
  - Boundary cases for selected rules return the expected score and reason behavior.
  - Malformed spec rows are recorded as controlled FAIL outcomes.
  - Clean-play runs produce zero alerts and score zero.
  - Empty evaluation windows process zero rows and zero alerts.
  - Invalid constraint values are rejected by the schema.
  - The full pipeline can be executed twice back-to-back without manual repair.
- Spec pass/fail results are queryable from spec_results.
- Oracle and PostgreSQL parity snapshots are generated from parity/*.sql for migration approval.

## 9. Operational Notes

- All timestamps are handled in UTC semantics at data-contract level.
- Pipeline is idempotent for local reruns when paired with 00_drop_objects.sql.
- Cleanup script ignores drop failures to keep reruns resilient.
- Full migration execution plan is documented in docs/postgresql-migration-guide.md.
- Active migration state and evidence are tracked in docs/postgresql-migration-status.md.

## 10. Known Gaps and Next Enhancements

- Add stricter JSON schema validation for behavior_specs.
- Extend scenario coverage for negative cases per rule.
- Add rule-threshold configuration table instead of hardcoded limits.
- Introduce run-level rollback/transaction strategy if partial failure policies are needed.
