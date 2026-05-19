-- Simple executable checks for Pokemon PoC
-- Run after schema, seed, and package deployment.
--
-- Test intent:
-- 1) Verify batch run generates at least one alert from seeded scenarios.
-- 2) Verify behavior suite execution produces passing specs.
-- 3) Emit summary output for quick terminal inspection.

SET SERVEROUTPUT ON;

DECLARE
  -- Run ids and aggregate counters used for assertions.
  l_run_id NUMBER;
  l_alert_count NUMBER;
  l_spec_run_id NUMBER;
  l_pass_count NUMBER;
  l_fail_count NUMBER;
BEGIN
  -- Execute integrity engine over recent test data window.
  integrity_engine_pkg.run_batch(
    p_from_ts => SYSTIMESTAMP - INTERVAL '1' DAY,
    p_to_ts => SYSTIMESTAMP,
    p_rule_version => 'POC-V1',
    p_run_id => l_run_id
  );

  SELECT COUNT(*) INTO l_alert_count
  FROM integrity_alerts
  WHERE run_id = l_run_id;

  DBMS_OUTPUT.PUT_LINE('Run ID: ' || l_run_id);
  DBMS_OUTPUT.PUT_LINE('Alert count: ' || l_alert_count);

  IF l_alert_count = 0 THEN
    -- Hard failure: seeded illegal move scenario should always trigger an alert.
    RAISE_APPLICATION_ERROR(-20001, 'Expected at least one alert for seeded illegal move scenario.');
  END IF;

  -- Execute SSD scenario suite and capture its run id.
  spec_runner_pkg.run_suite(
    p_suite_name => 'core',
    p_run_id => l_spec_run_id
  );

  SELECT COUNT(*) INTO l_pass_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'PASS';

  SELECT COUNT(*) INTO l_fail_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'FAIL';

  DBMS_OUTPUT.PUT_LINE('Spec run ID: ' || l_spec_run_id);
  DBMS_OUTPUT.PUT_LINE('Spec pass count: ' || l_pass_count);
  DBMS_OUTPUT.PUT_LINE('Spec fail count: ' || l_fail_count);

  IF l_pass_count = 0 THEN
    -- Hard failure: suite execution without any PASS indicates regression or bad seed/spec alignment.
    RAISE_APPLICATION_ERROR(-20002, 'Expected at least one passing behavior spec.');
  END IF;
END;
/

-- Explainability query sample
-- This output helps verify reason-code aggregation shape after tests.
SELECT reason_codes, COUNT(*) AS total_alerts
FROM integrity_alerts
GROUP BY reason_codes
ORDER BY total_alerts DESC;
