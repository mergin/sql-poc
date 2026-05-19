-- Pokemon Gym League Integrity Engine PoC
-- End-to-end deployment and verification script for SQL*Plus/SQLcl.
-- Usage example:
--   sqlplus user/password@db @sql/00_run_all.sql
--
-- Execution model:
-- - Fail fast on SQL error.
-- - Run idempotent setup flow from cleanup to demo analytics.
-- - Keep stage prompts explicit for easier troubleshooting.

-- Show executed statements and DBMS_OUTPUT messages in terminal output.
SET ECHO ON
SET FEEDBACK ON
SET SERVEROUTPUT ON
SET DEFINE OFF

-- Stop immediately if any statement fails.
WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === [1/7] Optional cleanup ===
@sql/00_drop_objects.sql

PROMPT === [2/7] Create schema ===
@sql/01_schema.sql

PROMPT === [3/7] Seed data ===
@sql/02_seed_data.sql

PROMPT === [4/7] Compile packages ===
@plsql/integrity_engine_pkg.pks
@plsql/integrity_engine_pkg.pkb
@plsql/spec_runner_pkg.pks
@plsql/spec_runner_pkg.pkb

PROMPT === [5/7] Execute tests ===
@tests/test_integrity_specs.sql
@tests/test_integrity_extended.sql

PROMPT === [6/7] Demo explainability queries ===
@sql/03_demo_queries.sql

PROMPT === [7/7] Done ===
PROMPT PoC pipeline completed successfully.
