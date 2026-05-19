-- Core PostgreSQL checks for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

DO $$
DECLARE
  l_run_id BIGINT;
  l_alert_count BIGINT;
  l_spec_run_id BIGINT;
  l_pass_count BIGINT;
BEGIN
  l_run_id := run_batch(now() - INTERVAL '1 day', now(), 'POC-V1');

  SELECT COUNT(*) INTO l_alert_count
  FROM integrity_alerts
  WHERE run_id = l_run_id;

  RAISE NOTICE 'Run ID: %, Alert count: %', l_run_id, l_alert_count;

  IF l_alert_count = 0 THEN
    RAISE EXCEPTION 'Expected at least one alert for seeded illegal move scenario.';
  END IF;

  l_spec_run_id := run_suite('core');

  SELECT COUNT(*) INTO l_pass_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'PASS';

  RAISE NOTICE 'Spec run ID: %, PASS count: %', l_spec_run_id, l_pass_count;

  IF l_pass_count = 0 THEN
    RAISE EXCEPTION 'Expected at least one passing behavior spec.';
  END IF;
END;
$$;
