-- PostgreSQL spec runner functions for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

CREATE OR REPLACE FUNCTION run_suite(
  p_suite_name TEXT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
  l_run_id BIGINT;
  l_status TEXT;
  l_details TEXT;
  l_trainer_id BIGINT;
  l_battle_id BIGINT;
  l_expect_alert INT;
  l_min_score NUMERIC;
  l_expected_reason TEXT;
  l_alert_count BIGINT;
  l_max_score NUMERIC;
  l_joined_reasons TEXT;
  spec_rec RECORD;
BEGIN
  l_run_id := run_batch(now() - INTERVAL '1 day', now(), 'POC-V1');

  FOR spec_rec IN
    SELECT spec_id, given_json, when_json, then_json
    FROM behavior_specs
    WHERE suite_name = p_suite_name
      AND active_flag = 'Y'
    ORDER BY priority, spec_id
  LOOP
    IF jsonb_typeof(spec_rec.given_json) IS NULL OR jsonb_typeof(spec_rec.then_json) IS NULL THEN
      l_status := 'FAIL';
      l_details := 'Spec JSON is invalid and could not be evaluated.';
      INSERT INTO spec_results (spec_id, run_id, status_value, details)
      VALUES (spec_rec.spec_id, l_run_id, l_status, l_details);
      CONTINUE;
    END IF;

    l_trainer_id := NULLIF(spec_rec.given_json ->> 'trainer_id', '')::BIGINT;
    l_battle_id := NULLIF(spec_rec.given_json ->> 'battle_id', '')::BIGINT;
    l_expect_alert := COALESCE((spec_rec.then_json ->> 'expect_alert')::INT, 1);
    l_min_score := NULLIF(spec_rec.then_json ->> 'min_score', '')::NUMERIC;
    l_expected_reason := NULLIF(spec_rec.then_json ->> 'expected_reason', '');

    SELECT COUNT(*), COALESCE(MAX(a.integrity_score), 0), COALESCE(string_agg(a.reason_codes, '|' ORDER BY a.alert_id), '')
      INTO l_alert_count, l_max_score, l_joined_reasons
      FROM integrity_alerts a
     WHERE a.run_id = l_run_id
       AND (l_trainer_id IS NULL OR a.trainer_id = l_trainer_id)
       AND (l_battle_id IS NULL OR a.battle_id = l_battle_id);

    IF l_expect_alert = 0 THEN
      IF l_alert_count = 0 THEN
        l_status := 'PASS';
        l_details := 'Expected no alerts and none were found.';
      ELSE
        l_status := 'FAIL';
        l_details := 'Expected no alerts but found ' || l_alert_count || '.';
      END IF;
    ELSE
      IF l_alert_count = 0 THEN
        l_status := 'FAIL';
        l_details := 'Expected alerts but none were found.';
      ELSIF l_min_score IS NOT NULL AND l_max_score < l_min_score THEN
        l_status := 'FAIL';
        l_details := 'Expected min score ' || l_min_score || ' but max score was ' || l_max_score || '.';
      ELSIF l_expected_reason IS NOT NULL AND POSITION(l_expected_reason IN l_joined_reasons) = 0 THEN
        l_status := 'FAIL';
        l_details := 'Expected reason ' || l_expected_reason || ' not found in ' || l_joined_reasons || '.';
      ELSE
        l_status := 'PASS';
        l_details := 'Spec contract validated for run ' || l_run_id || '.';
      END IF;
    END IF;

    INSERT INTO spec_results (spec_id, run_id, status_value, details)
    VALUES (spec_rec.spec_id, l_run_id, l_status, l_details);
  END LOOP;

  RETURN l_run_id;
END;
$$;
