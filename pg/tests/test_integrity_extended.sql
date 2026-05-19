-- Extended PostgreSQL checks for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

DO $$
DECLARE
  l_battle_id BIGINT;
  l_score_1 NUMERIC;
  l_score_2 NUMERIC;
  l_reasons_1 TEXT;
  l_reasons_2 TEXT;
  l_narrative_1 TEXT;
  l_narrative_2 TEXT;
  l_spec_run_id BIGINT;
  l_fail_count BIGINT;
BEGIN
  SELECT MAX(battle_id) INTO l_battle_id FROM battles WHERE trainer_id = 1;

  l_score_1 := score_battle(l_battle_id, 'POC-V1');
  l_reasons_1 := reason_codes(l_battle_id, 'POC-V1');
  l_narrative_1 := build_narrative(l_battle_id, 1, l_score_1, l_reasons_1);

  l_score_2 := score_battle(l_battle_id, 'POC-V1');
  l_reasons_2 := reason_codes(l_battle_id, 'POC-V1');
  l_narrative_2 := build_narrative(l_battle_id, 1, l_score_2, l_reasons_2);

  IF l_score_1 <> l_score_2 OR l_reasons_1 <> l_reasons_2 OR l_narrative_1 <> l_narrative_2 THEN
    RAISE EXCEPTION 'Deterministic replay check failed.';
  END IF;

  INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
  VALUES (
    'edge',
    '"bad-json-string"'::jsonb,
    '{"window_hours":24}'::jsonb,
    '{"expect_alert":1}'::jsonb,
    1,
    'Y'
  );

  l_spec_run_id := run_suite('edge');

  SELECT COUNT(*) INTO l_fail_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'FAIL';

  IF l_fail_count = 0 THEN
    RAISE EXCEPTION 'Expected malformed spec scenario to produce a FAIL result.';
  END IF;
END;
$$;
