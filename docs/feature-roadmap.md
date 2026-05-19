# Feature Roadmap

## Purpose

This roadmap prioritizes high-value enhancements for the Pokemon Gym League Integrity Engine PoC.
It maps each feature to SSD artifacts so implementation changes stay aligned with specs and tests.

## Prioritization Model

- Quick Wins: 1-2 days each
- Medium: up to 1 week each
- Advanced: 2-3 weeks each

Priority scoring guideline:

- Impact: analyst value and migration confidence
- Complexity: implementation and test effort
- Risk reduction: parity and operational safety improvement

## Quick Wins (1-2 Days)

### QW-01 Narrative Modes

Status:
Implemented on 2026-05-19.

Feature:
Add two narrative styles for alerts: analyst mode and demo mode.

Why now:
Improves explainability output quality without changing rule logic.

SSD updates:

- Funcspec: add functional requirement for narrative mode selection and output contract field narrative_mode.
- Techspec: document narrative template strategy and mode selector behavior.
- Tests: add assertions that both modes produce non-empty, deterministic text for the same alert.

Target files:

- docs/funcspec.md
- docs/techspec.md
- plsql/integrity_engine_pkg.pkb
- tests/test_integrity_extended.sql

Acceptance checks:

- Both modes render for the same alert id.
- Deterministic replay keeps mode-specific narrative stable.

### QW-02 Data Contract Validator

Status:
Implemented on 2026-05-19.

Feature:
Validate behavior_specs payloads before suite execution.

Why now:
Prevents malformed JSON and missing fields from producing noisy failures.

SSD updates:

- Funcspec: add non-functional requirement for contract validation and controlled failure handling.
- Techspec: define required JSON keys and validation flow.
- Tests: add malformed and missing-field cases with explicit expected error details.

Target files:

- docs/funcspec.md
- docs/techspec.md
- plsql/spec_runner_pkg.pkb
- tests/test_integrity_extended.sql

Acceptance checks:

- Invalid payloads fail with stable, parseable details.
- Valid payloads continue to run without regression.

### QW-03 Controlled Exceptions

Feature:
Add temporary allowlist entries with owner, reason, and expiry.

Why now:
Reduces operational noise while preserving auditability.

SSD updates:

- Funcspec: add requirement for temporary suppression with expiration.
- Techspec: add table design and evaluation precedence.
- Tests: verify suppression applies only before expiry and is logged.

Target files:

- docs/funcspec.md
- docs/techspec.md
- sql/01_schema.sql
- plsql/integrity_engine_pkg.pkb
- tests/test_integrity_specs.sql

Acceptance checks:

- Suppressed alerts are not persisted while exception is active.
- Expired exceptions no longer suppress alerts.

## Medium (Up to 1 Week)

### M-01 Rule Version A/B Runner

Feature:
Run two rule versions for the same window and compare deltas.

Why now:
Enables safer rule evolution and stronger stakeholder review.

SSD updates:

- Funcspec: add scenario for dual-version comparison outputs.
- Techspec: add comparison output model and run metadata contract.
- Tests: verify delta report fields and stable ordering.

Target files:

- docs/funcspec.md
- docs/techspec.md
- plsql/integrity_engine_pkg.pks
- plsql/integrity_engine_pkg.pkb
- sql/03_demo_queries.sql
- tests/test_integrity_extended.sql

Acceptance checks:

- Delta output includes score change, reason change, and alert presence change.
- Repeated runs with same input produce identical delta output.

### M-02 Analyst Feedback Loop

Feature:
Store analyst verdicts and compute rule quality indicators.

Why now:
Creates a measurable feedback cycle to tune noisy rules.

SSD updates:

- Funcspec: add stakeholder workflow for verdict capture and review metrics.
- Techspec: define verdict table and quality metric queries.
- Tests: validate metric calculations for seeded verdict outcomes.

Target files:

- docs/funcspec.md
- docs/techspec.md
- sql/01_schema.sql
- sql/03_demo_queries.sql
- tests/test_integrity_specs.sql

Acceptance checks:

- Verdict records link to alerts.
- Quality metrics update deterministically from seeded verdict data.

### M-03 Confidence Metric

Feature:
Separate confidence from severity score in alert outputs.

Why now:
Improves analyst prioritization and triage quality.

SSD updates:

- Funcspec: extend output contract with confidence_score.
- Techspec: define confidence scoring rules and boundaries.
- Tests: verify expected confidence behavior across positive and negative scenarios.

Target files:

- docs/funcspec.md
- docs/techspec.md
- sql/01_schema.sql
- plsql/integrity_engine_pkg.pkb
- tests/test_integrity_specs.sql

Acceptance checks:

- Alerts include both severity and confidence.
- Confidence remains deterministic for identical inputs.

## Advanced (2-3 Weeks)

### A-01 Explainability Tree

Feature:
Persist rule-by-rule evaluation traces with threshold evidence.

Why now:
Provides deep audit capability and rapid analyst debugging.

SSD updates:

- Funcspec: add explainability trace requirement and retention expectation.
- Techspec: define trace schema and serialization format.
- Tests: verify trace completeness for triggered and non-triggered rules.

Target files:

- docs/funcspec.md
- docs/techspec.md
- sql/01_schema.sql
- plsql/integrity_engine_pkg.pkb
- tests/test_integrity_extended.sql

Acceptance checks:

- Each alert stores a trace that explains rule outcomes and threshold values.
- Trace data reproduces consistently across replay runs.

### A-02 Time-Travel Replays

Feature:
Run historical replays using past rule versions and as-of timestamps.

Why now:
Supports audits, incident investigation, and migration confidence.

SSD updates:

- Funcspec: add replay-as-of functional requirement.
- Techspec: define version resolution and as-of query strategy.
- Tests: verify historical replays match expected archived outputs.

Target files:

- docs/funcspec.md
- docs/techspec.md
- plsql/integrity_engine_pkg.pks
- plsql/integrity_engine_pkg.pkb
- tests/test_pipeline_replay.sql

Acceptance checks:

- As-of replay resolves the correct rule version.
- Replay outputs match archived expected results.

### A-03 Parity Drift Trend Pack

Feature:
Store parity snapshot history and generate trend metrics.

Why now:
Turns migration parity into visible risk trends across iterations.

SSD updates:

- Funcspec: add migration parity reporting requirement.
- Techspec: define parity history table and trend query outputs.
- Tests: validate trend metrics from seeded snapshot history.

Target files:

- docs/funcspec.md
- docs/techspec.md
- parity/oracle_parity_report.sql
- parity/postgres_parity_report.sql
- sql/03_demo_queries.sql
- tests/test_integrity_extended.sql

Acceptance checks:

- Snapshot history is queryable by date and run id.
- Trend output highlights drift direction and magnitude.

## Suggested Delivery Sequence

1. QW-01 Narrative Modes
2. QW-02 Data Contract Validator
3. QW-03 Controlled Exceptions
4. M-03 Confidence Metric
5. M-01 Rule Version A/B Runner
6. M-02 Analyst Feedback Loop
7. A-01 Explainability Tree
8. A-02 Time-Travel Replays
9. A-03 Parity Drift Trend Pack

## Definition of Done for Each Feature

- Specs updated in docs/funcspec.md and docs/techspec.md.
- Implementation completed in SQL and PL/SQL scripts.
- Positive and negative tests added or updated.
- Replay determinism preserved.
- Demo or parity query updated when output contracts change.
