-- Pipeline replay test for Pokemon Gym League Integrity Engine PoC
--
-- This script runs the full deployment pipeline twice to validate that:
-- 1) cleanup removes prior PoC objects safely,
-- 2) schema and seed scripts rebuild the environment cleanly,
-- 3) package compilation still succeeds after a rerun,
-- 4) core and extended tests remain green on a second pass.

SET ECHO ON
SET FEEDBACK ON
SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Replay pass 1: full pipeline ===
@sql/00_run_all.sql

PROMPT === Replay pass 2: full pipeline after cleanup ===
@sql/00_run_all.sql

PROMPT === Replay validation complete ===
PROMPT The pipeline ran twice without manual intervention.
