-- Extended executable checks for Pokemon PoC
-- Run after the core verification script.
--
-- Test intent:
-- 1) Prove deterministic replay by comparing repeated evaluations.
-- 2) Prove boundary behavior for selected rules.
-- 3) Prove malformed SSD specs are handled as controlled FAIL rows.

SET SERVEROUTPUT ON;

DECLARE
  -- Temporary identity values for boundary scenarios.
  l_r2_trainer_id NUMBER;
  l_r4_trainer_id NUMBER;
  l_r5_trainer_id NUMBER;
  l_boundary_species_id NUMBER;
  l_r4_species_id NUMBER;
  l_r5_species_id NUMBER;
  l_master_orb_id NUMBER;
  l_battle_r2_1 NUMBER;
  l_battle_r2_2 NUMBER;
  l_battle_r2_3 NUMBER;
  l_battle_r4 NUMBER;
  l_battle_r5_1 NUMBER;
  l_battle_r5_2 NUMBER;
  l_score_first NUMBER;
  l_score_second NUMBER;
  l_reasons_first VARCHAR2(500);
  l_reasons_second VARCHAR2(500);
  l_narrative_first CLOB;
  l_narrative_second CLOB;
  l_narrative_demo_first CLOB;
  l_narrative_demo_second CLOB;
  l_mode_run_id NUMBER;
  l_mode_row_count NUMBER;
  l_spec_run_id NUMBER;
  l_spec_fail_count NUMBER;
  l_spec_total_count NUMBER;
  l_spec_contract_fail_count NUMBER;
BEGIN
  -- Create a unique roster for the win-streak boundary case.
  INSERT INTO trainers (trainer_name, home_region)
  VALUES ('Boundary Streak', 'Unova')
  RETURNING trainer_id INTO l_r2_trainer_id;

  INSERT INTO pokemon_species (species_name, type_primary, type_secondary)
  VALUES ('Eevee', 'Normal', NULL)
  RETURNING species_id INTO l_boundary_species_id;

  INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
  VALUES (l_r2_trainer_id, l_boundary_species_id, 50);

  -- The third win in a 20-minute window should trigger R2 exactly at the boundary.
  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r2_trainer_id, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '20' MINUTE, 'WIN', 'Boundary Gym');
  SELECT MAX(battle_id) INTO l_battle_r2_1 FROM battles WHERE trainer_id = l_r2_trainer_id;

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r2_trainer_id, 3, 'GREAT', SYSTIMESTAMP - INTERVAL '10' MINUTE, 'WIN', 'Boundary Gym');
  SELECT MAX(battle_id) INTO l_battle_r2_2 FROM battles WHERE trainer_id = l_r2_trainer_id;

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r2_trainer_id, 4, 'GREAT', SYSTIMESTAMP - INTERVAL '1' MINUTE, 'WIN', 'Boundary Gym');
  SELECT MAX(battle_id) INTO l_battle_r2_3 FROM battles WHERE trainer_id = l_r2_trainer_id;

  -- Direct scoring assertions make the replay boundary explicit.
  l_score_first := integrity_engine_pkg.score_battle(l_battle_r2_3, 'POC-V1');
  l_reasons_first := integrity_engine_pkg.reason_codes(l_battle_r2_3, 'POC-V1');
  l_narrative_first := integrity_engine_pkg.build_narrative(l_battle_r2_3, l_r2_trainer_id, l_score_first, l_reasons_first);

  l_score_second := integrity_engine_pkg.score_battle(l_battle_r2_3, 'POC-V1');
  l_reasons_second := integrity_engine_pkg.reason_codes(l_battle_r2_3, 'POC-V1');
  l_narrative_second := integrity_engine_pkg.build_narrative(l_battle_r2_3, l_r2_trainer_id, l_score_second, l_reasons_second);
  l_narrative_demo_first := integrity_engine_pkg.build_narrative(l_battle_r2_3, l_r2_trainer_id, l_score_first, l_reasons_first, 'DEMO');
  l_narrative_demo_second := integrity_engine_pkg.build_narrative(l_battle_r2_3, l_r2_trainer_id, l_score_second, l_reasons_second, 'DEMO');

  DBMS_OUTPUT.PUT_LINE('R2 boundary score: ' || l_score_first);
  DBMS_OUTPUT.PUT_LINE('R2 boundary reasons: ' || l_reasons_first);

  IF l_score_first <> 20 OR INSTR(l_reasons_first, 'R2') = 0 THEN
    RAISE_APPLICATION_ERROR(-20010, 'R2 boundary case did not score as expected at exactly three wins.');
  END IF;

  IF l_score_first <> l_score_second OR l_reasons_first <> l_reasons_second OR DBMS_LOB.COMPARE(l_narrative_first, l_narrative_second) <> 0 THEN
    RAISE_APPLICATION_ERROR(-20011, 'Deterministic replay check failed for repeated evaluation.');
  END IF;

  IF DBMS_LOB.COMPARE(l_narrative_demo_first, l_narrative_demo_second) <> 0 THEN
    RAISE_APPLICATION_ERROR(-20021, 'Demo narrative mode must be deterministic for repeated evaluation.');
  END IF;

  IF DBMS_LOB.COMPARE(l_narrative_first, l_narrative_demo_first) = 0 THEN
    RAISE_APPLICATION_ERROR(-20022, 'Analyst and demo narrative modes should produce different text styles.');
  END IF;

  IF INSTR(DBMS_LOB.SUBSTR(l_narrative_demo_first, 200, 1), 'Gym spotlight:') = 0 THEN
    RAISE_APPLICATION_ERROR(-20023, 'Demo narrative output did not include the expected style marker.');
  END IF;

  integrity_engine_pkg.run_batch_with_mode(
    p_from_ts => SYSTIMESTAMP - INTERVAL '1' DAY,
    p_to_ts => SYSTIMESTAMP,
    p_rule_version => 'POC-V1',
    p_narrative_mode => 'DEMO',
    p_run_id => l_mode_run_id
  );

  SELECT COUNT(*) INTO l_mode_row_count
  FROM integrity_alerts
  WHERE run_id = l_mode_run_id
    AND narrative_mode = 'DEMO';

  IF l_mode_row_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20024, 'run_batch_with_mode DEMO did not persist alerts with narrative_mode=DEMO.');
  END IF;

  -- Create a dedicated trainer for the rare-item boundary case.
  INSERT INTO trainers (trainer_name, home_region)
  VALUES ('Boundary Items', 'Kalos')
  RETURNING trainer_id INTO l_r4_trainer_id;

  INSERT INTO pokemon_species (species_name, type_primary, type_secondary)
  VALUES ('Snorlax', 'Normal', NULL)
  RETURNING species_id INTO l_r4_species_id;

  INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
  VALUES (l_r4_trainer_id, l_r4_species_id, 50);

  SELECT item_id INTO l_master_orb_id
  FROM items
  WHERE item_name = 'Master Orb';

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r4_trainer_id, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '3' MINUTE, 'LOSS', 'Boundary Arena')
  RETURNING battle_id INTO l_battle_r4;

  -- Exactly two rare item events should trigger R4 and no other seeded rules.
  INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
  VALUES (l_battle_r4, 1, 'TRAINER', l_r4_trainer_id, NULL, l_master_orb_id, 0, SYSTIMESTAMP - INTERVAL '2' MINUTE);

  INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
  VALUES (l_battle_r4, 2, 'TRAINER', l_r4_trainer_id, NULL, l_master_orb_id, 0, SYSTIMESTAMP - INTERVAL '90' SECOND);

  l_score_first := integrity_engine_pkg.score_battle(l_battle_r4, 'POC-V1');
  l_reasons_first := integrity_engine_pkg.reason_codes(l_battle_r4, 'POC-V1');

  DBMS_OUTPUT.PUT_LINE('R4 boundary score: ' || l_score_first);
  DBMS_OUTPUT.PUT_LINE('R4 boundary reasons: ' || l_reasons_first);

  IF l_score_first <> 10 OR INSTR(l_reasons_first, 'R4') = 0 THEN
    RAISE_APPLICATION_ERROR(-20012, 'R4 boundary case did not score as expected at exactly two rare item uses.');
  END IF;

  -- Create a dedicated trainer for the region-jump boundary case.
  INSERT INTO trainers (trainer_name, home_region)
  VALUES ('Boundary Travel', 'Galar')
  RETURNING trainer_id INTO l_r5_trainer_id;

  INSERT INTO pokemon_species (species_name, type_primary, type_secondary)
  VALUES ('Lapras', 'Water', 'Ice')
  RETURNING species_id INTO l_r5_species_id;

  INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
  VALUES (l_r5_trainer_id, l_r5_species_id, 50);

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r5_trainer_id, 3, 'GREAT', SYSTIMESTAMP - INTERVAL '30' MINUTE, 'WIN', 'North Port')
  RETURNING battle_id INTO l_battle_r5_1;

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_r5_trainer_id, 4, 'GREAT', SYSTIMESTAMP - INTERVAL '15' MINUTE, 'WIN', 'South Port')
  RETURNING battle_id INTO l_battle_r5_2;

  l_score_first := integrity_engine_pkg.score_battle(l_battle_r5_2, 'POC-V1');
  l_reasons_first := integrity_engine_pkg.reason_codes(l_battle_r5_2, 'POC-V1');

  DBMS_OUTPUT.PUT_LINE('R5 boundary score: ' || l_score_first);
  DBMS_OUTPUT.PUT_LINE('R5 boundary reasons: ' || l_reasons_first);

  IF l_score_first <> 15 OR INSTR(l_reasons_first, 'R5') = 0 THEN
    RAISE_APPLICATION_ERROR(-20013, 'R5 boundary case did not score as expected at exactly fifteen minutes.');
  END IF;

  -- Insert a malformed spec row and verify the runner records a controlled FAIL.
  INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
  VALUES (
    'edge',
    '{"trainer_id": 999',
    '{"window_hours": 24}',
    '{"expect_alert": 1}',
    1,
    'Y'
  );

  -- Insert valid JSON with missing required contract fields.
  INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
  VALUES (
    'edge',
    '{"battle_id": 1}',
    '{"window_hours": 24}',
    '{"expect_alert": 1}',
    2,
    'Y'
  );

  -- Insert valid JSON with invalid then.expect_alert value.
  INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
  VALUES (
    'edge',
    '{"trainer_id": 1}',
    '{"window_hours": 24}',
    '{"expect_alert": 2}',
    3,
    'Y'
  );

  spec_runner_pkg.run_suite(
    p_suite_name => 'edge',
    p_run_id => l_spec_run_id
  );

  SELECT COUNT(*) INTO l_spec_total_count
  FROM spec_results
  WHERE run_id = l_spec_run_id;

  SELECT COUNT(*) INTO l_spec_fail_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'FAIL';

  SELECT COUNT(*) INTO l_spec_contract_fail_count
  FROM spec_results
  WHERE run_id = l_spec_run_id
    AND status_value = 'FAIL'
    AND details LIKE 'CONTRACT_ERROR:%';

  DBMS_OUTPUT.PUT_LINE('Malformed spec suite run id: ' || l_spec_run_id);
  DBMS_OUTPUT.PUT_LINE('Malformed spec rows: ' || l_spec_total_count);
  DBMS_OUTPUT.PUT_LINE('Malformed spec fail count: ' || l_spec_fail_count);
  DBMS_OUTPUT.PUT_LINE('Contract validation fail count: ' || l_spec_contract_fail_count);

  IF l_spec_total_count = 0 OR l_spec_fail_count = 0 THEN
    RAISE_APPLICATION_ERROR(-20014, 'Malformed spec was not recorded as a controlled FAIL.');
  END IF;

  IF l_spec_contract_fail_count < 3 THEN
    RAISE_APPLICATION_ERROR(-20025, 'Expected malformed and missing-field contract failures were not fully recorded.');
  END IF;

  COMMIT;
END;
/

DECLARE
  -- Negative case: a clean battle should remain unflagged and score zero.
  l_clean_trainer_id NUMBER;
  l_clean_species_id NUMBER;
  l_clean_battle_id NUMBER;
  l_run_id NUMBER;
  l_alert_count NUMBER;
  l_score NUMBER;
  l_reasons VARCHAR2(500);
BEGIN
  INSERT INTO trainers (trainer_name, home_region)
  VALUES ('Normal Play', 'Paldea')
  RETURNING trainer_id INTO l_clean_trainer_id;

  INSERT INTO pokemon_species (species_name, type_primary, type_secondary)
  VALUES ('Bulbasaur', 'Grass', 'Poison')
  RETURNING species_id INTO l_clean_species_id;

  INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
  VALUES (l_clean_trainer_id, l_clean_species_id, 30);

  INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
  VALUES (l_clean_trainer_id, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '5' MINUTE, 'LOSS', 'Training Grounds')
  RETURNING battle_id INTO l_clean_battle_id;

  l_score := integrity_engine_pkg.score_battle(l_clean_battle_id, 'POC-V1');
  l_reasons := integrity_engine_pkg.reason_codes(l_clean_battle_id, 'POC-V1');

  DBMS_OUTPUT.PUT_LINE('Normal play score: ' || l_score);
  DBMS_OUTPUT.PUT_LINE('Normal play reasons: ' || l_reasons);

  IF l_score <> 0 OR l_reasons <> 'NONE' THEN
    RAISE_APPLICATION_ERROR(-20015, 'Normal play case should not generate risk.');
  END IF;

  integrity_engine_pkg.run_batch(
    p_from_ts => SYSTIMESTAMP - INTERVAL '10' MINUTE,
    p_to_ts => SYSTIMESTAMP,
    p_rule_version => 'POC-V1',
    p_run_id => l_run_id
  );

  SELECT COUNT(*) INTO l_alert_count
  FROM integrity_alerts
  WHERE run_id = l_run_id
    AND trainer_id = l_clean_trainer_id;

  IF l_alert_count <> 0 THEN
    RAISE_APPLICATION_ERROR(-20016, 'Normal play case should not create alerts.');
  END IF;
END;
/

DECLARE
  -- Negative case: an empty evaluation window should process zero rows and alert on nothing.
  l_run_id NUMBER;
  l_processed_count NUMBER;
  l_alert_count NUMBER;
BEGIN
  integrity_engine_pkg.run_batch(
    p_from_ts => SYSTIMESTAMP + INTERVAL '1' DAY,
    p_to_ts => SYSTIMESTAMP + INTERVAL '1' DAY + INTERVAL '5' MINUTE,
    p_rule_version => 'POC-V1',
    p_run_id => l_run_id
  );

  SELECT processed_count, alert_count
    INTO l_processed_count, l_alert_count
    FROM integrity_run_log
   WHERE run_id = l_run_id;

  DBMS_OUTPUT.PUT_LINE('Empty window processed count: ' || l_processed_count);
  DBMS_OUTPUT.PUT_LINE('Empty window alert count: ' || l_alert_count);

  IF l_processed_count <> 0 OR l_alert_count <> 0 THEN
    RAISE_APPLICATION_ERROR(-20017, 'Empty evaluation window should process zero rows and produce zero alerts.');
  END IF;
END;
/

DECLARE
  -- Negative case: schema constraints should reject invalid values consistently.
  l_failed BOOLEAN := FALSE;
BEGIN
  BEGIN
    INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
    VALUES (1, 2, 'GREAT', SYSTIMESTAMP, 'INVALID', 'Constraint Test');
  EXCEPTION
    WHEN OTHERS THEN
      l_failed := TRUE;
  END;

  IF NOT l_failed THEN
    RAISE_APPLICATION_ERROR(-20018, 'Invalid battle result value should have been rejected.');
  END IF;

  l_failed := FALSE;

  BEGIN
    INSERT INTO spec_results (spec_id, run_id, status_value, details)
    VALUES (1, NULL, 'BAD', 'Should fail');
  EXCEPTION
    WHEN OTHERS THEN
      l_failed := TRUE;
  END;

  IF NOT l_failed THEN
    RAISE_APPLICATION_ERROR(-20019, 'Invalid spec result status should have been rejected.');
  END IF;

  l_failed := FALSE;

  BEGIN
    INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version)
    VALUES ('RX', 'Bad Flag Test', 1, 'Z', 'POC-V1');
  EXCEPTION
    WHEN OTHERS THEN
      l_failed := TRUE;
  END;

  IF NOT l_failed THEN
    RAISE_APPLICATION_ERROR(-20020, 'Invalid enabled_flag value should have been rejected.');
  END IF;
END;
/
