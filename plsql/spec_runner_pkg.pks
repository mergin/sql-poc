CREATE OR REPLACE PACKAGE spec_runner_pkg AS
  -- Executes one behavior suite from behavior_specs and writes PASS/FAIL rows.
  -- p_run_id returns the integrity_engine_pkg run used as the evaluation baseline.
  PROCEDURE run_suite(
    p_suite_name IN VARCHAR2,
    p_run_id     OUT NUMBER
  );
END spec_runner_pkg;
/
