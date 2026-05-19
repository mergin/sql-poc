-- PostgreSQL end-to-end pipeline for Pokemon Gym League Integrity Engine PoC

\set ON_ERROR_STOP on

\echo === [1/7] Optional cleanup ===
\i pg/sql/00_drop_objects.sql

\echo === [2/7] Create schema ===
\i pg/sql/01_schema.sql

\echo === [3/7] Seed data ===
\i pg/sql/02_seed_data.sql

\echo === [4/7] Create PL/pgSQL functions ===
\i pg/plpgsql/integrity_engine.sql
\i pg/plpgsql/spec_runner.sql

\echo === [5/7] Execute tests ===
\i pg/tests/test_integrity_specs.sql
\i pg/tests/test_integrity_extended.sql

\echo === [6/7] Demo explainability queries ===
\i pg/sql/03_demo_queries.sql

\echo === [7/7] Done ===
\echo PostgreSQL PoC pipeline completed successfully.
