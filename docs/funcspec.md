<!-- markdownlint-disable MD022 MD032 -->

<!-- markdownlint-disable MD022 MD032 -->

# Functional Specification

## Project
Pokemon Gym League Integrity Engine PoC

## Document Control
- Version: 0.1
- Date: 2026-05-19
- Status: Draft
- Owner: Data Platform Engineering
- Method: SSD (Spec Driven Development)

## 1. Purpose
Build a fun proof of concept that evaluates Pokemon gym battle activity for suspicious patterns, then generates readable integrity alerts and short narrative summaries.

The project is intentionally spec-first:
1. Write behavior specs before logic.
2. Encode executable scenarios before implementation.
3. Build SQL and PL/SQL only after the scenarios are agreed and testable.

## 2. Scope
### In Scope
- Store trainers, Pokemon species, teams, battles, moves, items, and league ranks.
- Evaluate battle integrity rules in batch mode.
- Compute a fairness or integrity score for each battle or trainer event.
- Generate narrative alerts that explain the reason for flagging.
- Persist run logs and scenario test results.
- Support deterministic replay of the same input.

### Out of Scope
- Real-time battle simulation.
- External Pokemon data APIs.
- Animated UI or game client integration.
- Competitive balance tuning for live play.

## 3. Business Goals
- Demonstrate SQL and PL/SQL using a theme that is easy to understand and fun to present.
- Show how SSD turns business behavior into executable tests.
- Produce explainable alerts instead of opaque scores.
- Keep all behavior deterministic and auditable.

## 4. Stakeholders
- Game Integrity Analyst: reviews flagged trainers and battles.
- Product Owner: validates rule definitions and thresholds.
- Data Engineer: maintains schema and batch jobs.
- PL/SQL Developer: implements packages and scoring logic.
- QA Engineer: validates scenarios and regression coverage.

## 5. Assumptions and Constraints
- This is a fictional or synthetic Pokemon-inspired dataset.
- All naming may be adapted if a different theme is desired later.
- Rules are deterministic and versioned.
- Battle timestamps are stored in UTC.
- The PoC uses batch processing rather than live event streams.

## 6. High-Level Architecture
1. Seed synthetic trainers, teams, and battle history.
2. Derive analytic signals from battle events.
3. Run integrity rules over a selected time window.
4. Persist alerts, reason codes, fairness scores, and narratives.
5. Execute spec scenarios and compare actual output to expected output.

## 7. Functional Requirements
### FR-001 Battle Evaluation
The system shall evaluate integrity rules against battles and trainer activity within a selected batch window.

### FR-002 Fairness Score
The system shall compute an integrity or fairness score from 0 to 100 for each flagged battle or trainer event.

### FR-003 Reason Codes
The system shall persist one or more reason codes for each alert.

### FR-004 Narrative Generation
The system shall generate a short narrative summary describing why the event was flagged.

### FR-005 Run Logging
The system shall persist batch run metadata including start time, end time, status, and alert counts.

### FR-006 Deterministic Replay
The system shall return identical scores, reasons, and narratives when rerun with the same input and rule version.

### FR-007 Scenario Validation
The system shall support Given/When/Then behavior scenarios and store pass or fail results.

### FR-008 Explainability Queries
The system shall expose SQL queries for top suspicious trainers, top triggered rules, and integrity by league tier.

### FR-009 Narrative Mode Selection
The system shall support at least two deterministic narrative styles, ANALYST and DEMO, and record the selected narrative mode with each persisted alert.

## 8. Non-Functional Requirements
### NFR-001 Performance
The batch job shall process the PoC dataset in under 2 minutes on development hardware.

### NFR-002 Auditability
Each alert shall include run id, rule version, and created timestamp.

### NFR-003 Maintainability
Rules shall be stored as data where practical, not embedded only in package code.

### NFR-004 Testability
All priority scenarios shall be executable automatically and produce repeatable results.

### NFR-005 Contract Validation
Behavior spec payloads shall be validated for required JSON sections, required fields, and value ranges before execution, with controlled fail outcomes persisted in spec_results.

## 9. Data Model
### 9.1 Core Tables
- trainers(trainer_id, trainer_name, home_region, created_at)
- pokemon_species(species_id, species_name, type_primary, type_secondary)
- trainer_rosters(roster_id, trainer_id, species_id, level, caught_at)
- moves(move_id, move_name, move_type, power)
- legal_movesets(species_id, move_id, legal_flag, game_version)
- items(item_id, item_name, rarity, is_consumable)
- battles(battle_id, trainer_id, opponent_id, league_tier, battle_ts, result, battle_location)
- battle_events(event_id, battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
- league_ranks(rank_id, trainer_id, league_tier, rank_value, effective_ts)
- integrity_rules(rule_id, rule_name, severity_weight, enabled_flag, rule_version)
- integrity_alerts(alert_id, battle_id, trainer_id, run_id, integrity_score, reason_codes, narrative, created_at)
- integrity_run_log(run_id, from_ts, to_ts, started_at, ended_at, status, processed_count, alert_count)
- behavior_specs(spec_id, suite_name, given_json, when_json, then_json, priority)
- spec_results(spec_result_id, spec_id, run_id, status, details, executed_at)

### 9.2 Output Contract
For each alert:
- integrity_score: numeric 0..100
- reason_codes: delimited list of codes
- narrative: human-readable text
- narrative_mode: ANALYST or DEMO
- triggered_rules: list of rule ids

## 10. Integrity Rules
### R1 Impossible Moveset
Flag battles where a Pokemon uses a move that is not legal for that species in the configured game version.

### R2 Win Streak Spike
Flag trainers whose win streak and rank gain exceed the expected baseline by a large margin within a short interval.

### R3 Team Clone Pattern
Flag multiple trainers using the same full 6-Pokemon composition across many battles.

### R4 Item Abuse Burst
Flag unusually high usage of rare or powerful items in a short battle window.

### R5 Region Jump Improbability
Flag activity patterns that imply impossible travel between battle locations or home regions in an unrealistically short time.

### R6 Repeated Mirror Match Pattern
Flag cases where the same trainer repeatedly faces highly similar opponent compositions over a short period, suggesting collusion or farm behavior.

## 11. SSD Workflow
### Stage A: Spec Definition
- Author scenarios in behavior_specs.
- Review them with product and integrity stakeholders.
- Freeze scenario priorities for the sprint.

### Stage B: Test Harness
- Build a spec runner package that executes the scenarios.
- Keep expected outputs explicit in the spec tables.
- Ensure failing scenarios are visible before implementation.

### Stage C: Engine Implementation
- Implement package specs and bodies for scoring and narratives.
- Keep signatures stable once scenarios are approved.
- Use configuration tables for thresholds where possible.

### Stage D: Validation
- Run the full scenario suite.
- Verify deterministic replay.
- Review alert narratives and explainability queries.

## 12. Scenario Catalog
### SCN-001 Illegal Move Detected
Given a battle where a Pokemon uses a move that is not legal for that species.
When the integrity engine runs for that battle.
Then an alert is created with reason R1 and score at least 85.

### SCN-002 Rank Spike After Streak
Given a trainer with a long win streak and rapid rank increase.
When the integrity engine runs for the selected time window.
Then an alert is created with reason R2 and the narrative mentions rank acceleration.

### SCN-003 Duplicate Team Cluster
Given three trainers with the same full team composition across multiple battles.
When the integrity engine runs.
Then alerts are created with reason R3 for the affected trainers.

### SCN-004 Rare Item Burst
Given repeated use of rare items in a short interval.
When the integrity engine runs.
Then an alert is created with reason R4 and the narrative mentions item usage burst.

### SCN-005 Impossible Region Hop
Given two battles that imply an impossible location jump within a short time.
When the integrity engine runs.
Then an alert is created with reason R5.

### SCN-006 Deterministic Replay
Given the same input data and rule version.
When the integrity engine runs twice.
Then the scores, reason codes, and narratives are identical for each battle id.

### SCN-007 No False Flag on Normal Play
Given a trainer with legal moves, moderate rank growth, and no unusual item use.
When the integrity engine runs.
Then no alert is created for that trainer.

### SCN-008 Explainability Query Returns Results
Given seeded alert data.
When the explainability queries are executed.
Then top suspicious trainers and top triggered rules are returned.

### SCN-009 Narrative Mode Determinism
Given the same battle, score, and reason set.
When narrative output is generated in ANALYST mode and DEMO mode multiple times.
Then each mode is deterministic across retries and the two modes produce different style text.

### SCN-010 Spec Contract Validation
Given behavior spec rows with malformed JSON, missing required fields, or invalid value ranges.
When the spec runner executes the suite.
Then controlled FAIL rows are written with stable CONTRACT_ERROR details and suite execution continues.

## 13. Acceptance Criteria
- AC-001 At least 8 behavior scenarios are defined before package body implementation is finalized.
- AC-002 At least 6 automated scenario tests pass.
- AC-003 Every alert includes a narrative and reason codes.
- AC-004 Deterministic replay produces the same results across two runs.
- AC-005 Explainability queries return meaningful output on seeded data.
- AC-006 At least one scenario validates a negative case with no alert generated.
- AC-007 Narrative mode is stored with each alert and supports ANALYST and DEMO values.
- AC-008 Invalid behavior spec contracts are recorded as controlled FAIL results with parseable CONTRACT_ERROR details.

## 14. Risks and Mitigations
- Risk: The theme may feel too playful for some audiences.
  - Mitigation: Present it as a data integrity engine with a fun skin, not as a toy.
- Risk: Rules overlap and inflate scores.
  - Mitigation: Cap scores at 100 and normalize overlapping rule contributions.
- Risk: The data model becomes too game-specific.
  - Mitigation: Keep the engine generic enough to retheme later.
- Risk: Time handling creates inconsistent results.
  - Mitigation: Use UTC only and record all timestamps with consistent precision.

## 15. Deliverables
- pokemon-funcspec.md
- schema DDL scripts
- seed data scripts
- PL/SQL package specification and body files
- scenario test scripts
- demo queries and sample outputs

## 16. Traceability Matrix
- FR-001 -> SCN-001, SCN-002, SCN-003, SCN-004, SCN-005
- FR-002 -> SCN-001, SCN-002, SCN-003, SCN-004, SCN-005, SCN-006
- FR-003 -> SCN-001, SCN-002, SCN-003, SCN-004, SCN-005
- FR-004 -> SCN-002, SCN-004, SCN-005
- FR-005 -> integrity_run_log validation
- FR-006 -> SCN-006
- FR-007 -> SCN-001 through SCN-008
- FR-008 -> SCN-008
- FR-009 -> SCN-009
- NFR-005 -> SCN-010

## 17. Open Decisions
- Final threshold values for win streak spikes and item abuse.
- Whether to use utPLSQL or pure SQL assertion scripts.
- Narrative tone: serious analyst language or playful gym leader style.
- Whether the theme should stay Pokemon-inspired or be generalized for a future retheme.
