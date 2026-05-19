-- PostgreSQL pipeline replay test for Pokemon Gym League Integrity Engine PoC

\set ON_ERROR_STOP on

\echo === Replay pass 1 ===
\i pg/sql/00_run_all.sql

\echo === Replay pass 2 ===
\i pg/sql/00_run_all.sql

\echo Replay pipeline completed twice successfully.
