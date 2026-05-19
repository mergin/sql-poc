CREATE OR REPLACE PACKAGE BODY spec_runner_pkg AS
  -- Validates JSON shape and required fields for one behavior spec row.
  -- Returns NULL for valid input, otherwise a stable CONTRACT_ERROR message.
  FUNCTION validate_contract(
    p_given_json IN CLOB,
    p_when_json  IN CLOB,
    p_then_json  IN CLOB
  ) RETURN VARCHAR2 IS
    l_has_trainer_id NUMBER;
    l_has_battle_id NUMBER;
    l_has_window_hours NUMBER;
    l_has_expect_alert NUMBER;
    l_battle_id NUMBER;
    l_window_hours NUMBER;
    l_expect_alert NUMBER;
    l_min_score NUMBER;
  BEGIN
    IF p_given_json IS NULL OR p_when_json IS NULL OR p_then_json IS NULL THEN
      RETURN 'CONTRACT_ERROR: required_json_section_missing';
    END IF;

    IF NOT p_given_json IS JSON THEN
      RETURN 'CONTRACT_ERROR: invalid_json.given_json';
    END IF;

    IF NOT p_when_json IS JSON THEN
      RETURN 'CONTRACT_ERROR: invalid_json.when_json';
    END IF;

    IF NOT p_then_json IS JSON THEN
      RETURN 'CONTRACT_ERROR: invalid_json.then_json';
    END IF;

    SELECT CASE WHEN JSON_EXISTS(p_given_json, '$.trainer_id') THEN 1 ELSE 0 END,
           CASE WHEN JSON_EXISTS(p_given_json, '$.battle_id') THEN 1 ELSE 0 END,
           CASE WHEN JSON_EXISTS(p_when_json, '$.window_hours') THEN 1 ELSE 0 END,
           CASE WHEN JSON_EXISTS(p_then_json, '$.expect_alert') THEN 1 ELSE 0 END
      INTO l_has_trainer_id, l_has_battle_id, l_has_window_hours, l_has_expect_alert
      FROM dual;

    IF l_has_trainer_id = 0 THEN
      RETURN 'CONTRACT_ERROR: missing_field.given_json.trainer_id';
    END IF;

    IF l_has_window_hours = 0 THEN
      RETURN 'CONTRACT_ERROR: missing_field.when_json.window_hours';
    END IF;

    IF l_has_expect_alert = 0 THEN
      RETURN 'CONTRACT_ERROR: missing_field.then_json.expect_alert';
    END IF;

    IF l_has_battle_id = 1 THEN
      l_battle_id := JSON_VALUE(p_given_json, '$.battle_id' RETURNING NUMBER NULL ON ERROR);
      IF l_battle_id IS NULL THEN
        RETURN 'CONTRACT_ERROR: invalid_type.given_json.battle_id';
      END IF;
    END IF;

    l_window_hours := JSON_VALUE(p_when_json, '$.window_hours' RETURNING NUMBER NULL ON ERROR);
    IF l_window_hours IS NULL OR l_window_hours <= 0 THEN
      RETURN 'CONTRACT_ERROR: invalid_value.when_json.window_hours';
    END IF;

    l_expect_alert := JSON_VALUE(p_then_json, '$.expect_alert' RETURNING NUMBER NULL ON ERROR);
    IF l_expect_alert IS NULL OR l_expect_alert NOT IN (0, 1) THEN
      RETURN 'CONTRACT_ERROR: invalid_value.then_json.expect_alert';
    END IF;

    l_min_score := JSON_VALUE(p_then_json, '$.min_score' RETURNING NUMBER NULL ON ERROR);
    IF l_min_score IS NOT NULL AND (l_min_score < 0 OR l_min_score > 100) THEN
      RETURN 'CONTRACT_ERROR: invalid_value.then_json.min_score';
    END IF;

    RETURN NULL;
  END validate_contract;

  -- Runs a named suite by first executing a fresh integrity batch, then validating
  -- each spec record against generated alerts.
  PROCEDURE run_suite(
    p_suite_name IN VARCHAR2,
    p_run_id     OUT NUMBER
  ) IS
    -- Run metadata and per-spec evaluation variables.
    l_run_id NUMBER;
    l_status VARCHAR2(10);
    l_details CLOB;
    l_trainer_id NUMBER;
    l_battle_id NUMBER;
    l_expect_alert NUMBER;
    l_min_score NUMBER;
    l_expected_reason VARCHAR2(20);
    l_alert_count NUMBER;
    l_max_score NUMBER;
    l_joined_reasons VARCHAR2(4000);
    l_contract_error VARCHAR2(200);
  BEGIN
    -- Generate alert baseline once per suite run.
    integrity_engine_pkg.run_batch(
      p_from_ts => SYSTIMESTAMP - INTERVAL '1' DAY,
      p_to_ts => SYSTIMESTAMP,
      p_rule_version => 'POC-V1',
      p_run_id => l_run_id
    );

    FOR spec_rec IN (
      SELECT spec_id, given_json, when_json, then_json
      FROM behavior_specs
      WHERE suite_name = p_suite_name
        AND active_flag = 'Y'
      ORDER BY priority, spec_id
    ) LOOP
      -- Contract validation failures are recorded as controlled FAIL rows.
      l_contract_error := validate_contract(spec_rec.given_json, spec_rec.when_json, spec_rec.then_json);
      IF l_contract_error IS NOT NULL THEN
        l_status := 'FAIL';
        l_details := l_contract_error;
        INSERT INTO spec_results (spec_id, run_id, status_value, details)
        VALUES (spec_rec.spec_id, l_run_id, l_status, l_details);
        CONTINUE;
      END IF;

      -- Parse JSON contract fields with NULL ON ERROR to keep malformed specs non-fatal.
      l_trainer_id := JSON_VALUE(spec_rec.given_json, '$.trainer_id' RETURNING NUMBER NULL ON ERROR);
      l_battle_id := JSON_VALUE(spec_rec.given_json, '$.battle_id' RETURNING NUMBER NULL ON ERROR);
      l_expect_alert := NVL(JSON_VALUE(spec_rec.then_json, '$.expect_alert' RETURNING NUMBER NULL ON ERROR), 1);
      l_min_score := JSON_VALUE(spec_rec.then_json, '$.min_score' RETURNING NUMBER NULL ON ERROR);
      l_expected_reason := JSON_VALUE(spec_rec.then_json, '$.expected_reason' RETURNING VARCHAR2(20) NULL ON ERROR);

      SELECT COUNT(*), NVL(MAX(a.integrity_score), 0), NVL(LISTAGG(a.reason_codes, '|') WITHIN GROUP (ORDER BY a.alert_id), '')
        INTO l_alert_count, l_max_score, l_joined_reasons
        FROM integrity_alerts a
       WHERE a.run_id = l_run_id
         AND (l_trainer_id IS NULL OR a.trainer_id = l_trainer_id)
         AND (l_battle_id IS NULL OR a.battle_id = l_battle_id);

      -- Branch 1: explicit expectation that no alerts should exist.
      IF l_expect_alert = 0 THEN
        IF l_alert_count = 0 THEN
          l_status := 'PASS';
          l_details := 'Expected no alerts and none were found.';
        ELSE
          l_status := 'FAIL';
          l_details := 'Expected no alerts but found ' || l_alert_count || '.';
        END IF;
      ELSE
        -- Branch 2: alert expected; validate presence, score floor, and reason membership.
        IF l_alert_count = 0 THEN
          l_status := 'FAIL';
          l_details := 'Expected alerts but none were found.';
        ELSIF l_min_score IS NOT NULL AND l_max_score < l_min_score THEN
          l_status := 'FAIL';
          l_details := 'Expected min score ' || l_min_score || ' but max score was ' || l_max_score || '.';
        ELSIF l_expected_reason IS NOT NULL AND INSTR(l_joined_reasons, l_expected_reason) = 0 THEN
          l_status := 'FAIL';
          l_details := 'Expected reason ' || l_expected_reason || ' not found in ' || l_joined_reasons || '.';
        ELSE
          l_status := 'PASS';
          l_details := 'Spec contract validated for run ' || l_run_id || '.';
        END IF;
      END IF;

      -- Persist each spec result for regression visibility.
      INSERT INTO spec_results (spec_id, run_id, status_value, details)
      VALUES (spec_rec.spec_id, l_run_id, l_status, l_details);
    END LOOP;

    p_run_id := l_run_id;
    -- Commit both baseline run outputs and suite evaluation rows atomically.
    COMMIT;
  END run_suite;
END spec_runner_pkg;
/
