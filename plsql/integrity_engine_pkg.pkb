CREATE OR REPLACE PACKAGE BODY integrity_engine_pkg AS
  -- Internal helper that evaluates each rule independently and returns 0/1 flags.
  -- Keeping all flags in one place ensures scoring and reason generation stay consistent.
  PROCEDURE evaluate_rules(
    p_battle_id     IN NUMBER,
    p_rule_version  IN VARCHAR2,
    p_r1            OUT NUMBER,
    p_r2            OUT NUMBER,
    p_r3            OUT NUMBER,
    p_r4            OUT NUMBER,
    p_r5            OUT NUMBER,
    p_r6            OUT NUMBER
  ) IS
    -- Battle context used across rule checks.
    l_trainer_id battles.trainer_id%TYPE;
    l_opponent_id battles.opponent_id%TYPE;
    l_battle_ts battles.battle_ts%TYPE;
    l_location battles.battle_location%TYPE;
    l_prev_location battles.battle_location%TYPE;
    l_prev_ts battles.battle_ts%TYPE;
    l_cnt NUMBER;
    l_team_signature VARCHAR2(1000);
  BEGIN
    -- Default all rule flags to not-triggered.
    p_r1 := 0;
    p_r2 := 0;
    p_r3 := 0;
    p_r4 := 0;
    p_r5 := 0;
    p_r6 := 0;

    SELECT b.trainer_id, b.opponent_id, b.battle_ts, b.battle_location
      INTO l_trainer_id, l_opponent_id, l_battle_ts, l_location
      FROM battles b
     WHERE b.battle_id = p_battle_id;

    -- R1: Impossible moveset in the battle window.
    -- Count event rows where no legal move mapping exists for this rule version.
    SELECT COUNT(*)
      INTO l_cnt
      FROM (
        SELECT e.event_id
          FROM battle_events e
          JOIN battles b ON b.battle_id = e.battle_id
          LEFT JOIN trainer_rosters tr
            ON tr.trainer_id = b.trainer_id
          LEFT JOIN legal_movesets lm
            ON lm.species_id = tr.species_id
           AND lm.move_id = e.move_id
           AND lm.game_version = p_rule_version
           AND lm.legal_flag = 'Y'
         WHERE e.battle_id = p_battle_id
           AND e.move_id IS NOT NULL
         GROUP BY e.event_id
        HAVING COUNT(lm.move_id) = 0
      );

    IF l_cnt > 0 THEN
      p_r1 := 1;
    END IF;

    -- R2: Win streak spike in a short rolling window.
    -- Uses simple thresholding for PoC clarity.
    SELECT COUNT(*)
      INTO l_cnt
      FROM battles b
     WHERE b.trainer_id = l_trainer_id
       AND b.result_value = 'WIN'
       AND b.battle_ts BETWEEN l_battle_ts - INTERVAL '20' MINUTE AND l_battle_ts;

    IF l_cnt >= 3 THEN
      p_r2 := 1;
    END IF;

    -- R3: Team clone pattern, same team signature shared by multiple trainers.
    -- LISTAGG creates a deterministic composition signature.
    SELECT LISTAGG(tr.species_id, ',') WITHIN GROUP (ORDER BY tr.species_id)
      INTO l_team_signature
      FROM trainer_rosters tr
     WHERE tr.trainer_id = l_trainer_id;

    SELECT COUNT(*)
      INTO l_cnt
      FROM (
        SELECT tr2.trainer_id,
               LISTAGG(tr2.species_id, ',') WITHIN GROUP (ORDER BY tr2.species_id) AS team_signature
          FROM trainer_rosters tr2
         GROUP BY tr2.trainer_id
      ) teams
     WHERE teams.team_signature = l_team_signature;

    IF l_cnt > 1 THEN
      p_r3 := 1;
    END IF;

    -- R4: Item abuse burst, rare item usage in this battle.
    SELECT COUNT(*)
      INTO l_cnt
      FROM battle_events e
      JOIN items i ON i.item_id = e.item_id
     WHERE e.battle_id = p_battle_id
       AND i.rarity = 'RARE';

    IF l_cnt >= 2 THEN
      p_r4 := 1;
    END IF;

    -- R5: Region jump improbability across adjacent trainer battles.
    -- Compares current battle location to immediately prior location.
    BEGIN
      SELECT b2.battle_location, b2.battle_ts
        INTO l_prev_location, l_prev_ts
        FROM (
          SELECT b1.battle_location, b1.battle_ts
            FROM battles b1
           WHERE b1.trainer_id = l_trainer_id
             AND b1.battle_ts < l_battle_ts
           ORDER BY b1.battle_ts DESC
        ) b2
       WHERE ROWNUM = 1;

      IF l_prev_location <> l_location
         AND l_battle_ts - l_prev_ts <= INTERVAL '15' MINUTE THEN
        p_r5 := 1;
      END IF;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        -- No prior battle means jump analysis is not applicable.
        NULL;
    END;

    -- R6: Repeated mirror matchup with same opponent in short interval.
    SELECT COUNT(*)
      INTO l_cnt
      FROM battles b
     WHERE b.trainer_id = l_trainer_id
       AND b.opponent_id = l_opponent_id
       AND b.battle_ts BETWEEN l_battle_ts - INTERVAL '1' DAY AND l_battle_ts;

    IF l_cnt >= 3 THEN
      p_r6 := 1;
    END IF;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      -- If battle context is missing, keep all flags off for safe fallback behavior.
      p_r1 := 0;
      p_r2 := 0;
      p_r3 := 0;
      p_r4 := 0;
      p_r5 := 0;
      p_r6 := 0;
  END evaluate_rules;

  FUNCTION score_battle(
    p_battle_id     IN NUMBER,
    p_rule_version  IN VARCHAR2 DEFAULT 'POC-V1'
  ) RETURN NUMBER IS
    -- Final score is additive with hard cap at 100.
    l_score NUMBER := 0;
    l_r1 NUMBER := 0;
    l_r2 NUMBER := 0;
    l_r3 NUMBER := 0;
    l_r4 NUMBER := 0;
    l_r5 NUMBER := 0;
    l_r6 NUMBER := 0;
  BEGIN
    -- Evaluate once, then reuse flags for weight aggregation.
    evaluate_rules(p_battle_id, p_rule_version, l_r1, l_r2, l_r3, l_r4, l_r5, l_r6);

    -- Weights currently mirror integrity_rules seed values.
    IF l_r1 = 1 THEN l_score := l_score + 40; END IF;
    IF l_r2 = 1 THEN l_score := l_score + 20; END IF;
    IF l_r3 = 1 THEN l_score := l_score + 15; END IF;
    IF l_r4 = 1 THEN l_score := l_score + 10; END IF;
    IF l_r5 = 1 THEN l_score := l_score + 15; END IF;
    IF l_r6 = 1 THEN l_score := l_score + 10; END IF;

    IF l_score > 100 THEN
      l_score := 100;
    END IF;

    RETURN l_score;
  END score_battle;

  FUNCTION reason_codes(
    p_battle_id     IN NUMBER,
    p_rule_version  IN VARCHAR2 DEFAULT 'POC-V1'
  ) RETURN VARCHAR2 IS
    -- Build a stable, comma-delimited reason string from triggered flags.
    l_r1 NUMBER := 0;
    l_r2 NUMBER := 0;
    l_r3 NUMBER := 0;
    l_r4 NUMBER := 0;
    l_r5 NUMBER := 0;
    l_r6 NUMBER := 0;
    l_reasons VARCHAR2(500) := NULL;
  BEGIN
    evaluate_rules(p_battle_id, p_rule_version, l_r1, l_r2, l_r3, l_r4, l_r5, l_r6);

    IF l_r1 = 1 THEN l_reasons := l_reasons || ',R1'; END IF;
    IF l_r2 = 1 THEN l_reasons := l_reasons || ',R2'; END IF;
    IF l_r3 = 1 THEN l_reasons := l_reasons || ',R3'; END IF;
    IF l_r4 = 1 THEN l_reasons := l_reasons || ',R4'; END IF;
    IF l_r5 = 1 THEN l_reasons := l_reasons || ',R5'; END IF;
    IF l_r6 = 1 THEN l_reasons := l_reasons || ',R6'; END IF;

    IF l_reasons IS NOT NULL THEN
      -- Remove leading comma from accumulator pattern.
      l_reasons := LTRIM(l_reasons, ',');
    END IF;

    RETURN NVL(l_reasons, 'NONE');
  END reason_codes;

  FUNCTION build_narrative(
    p_battle_id    IN NUMBER,
    p_trainer_id   IN NUMBER,
    p_score        IN NUMBER,
    p_reasons      IN VARCHAR2,
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST'
  ) RETURN CLOB IS
    -- Human-readable narrative fields resolved from trainer and battle context.
    l_name trainers.trainer_name%TYPE;
    l_result battles.result_value%TYPE;
    l_tier battles.league_tier%TYPE;
    l_location battles.battle_location%TYPE;
    l_mode VARCHAR2(20);
  BEGIN
    SELECT t.trainer_name, b.result_value, b.league_tier, b.battle_location
      INTO l_name, l_result, l_tier, l_location
      FROM trainers t
      JOIN battles b ON b.trainer_id = t.trainer_id
     WHERE t.trainer_id = p_trainer_id
       AND b.battle_id = p_battle_id;

        l_mode := UPPER(NVL(p_narrative_mode, 'ANALYST'));

        IF l_mode = 'DEMO' THEN
          RETURN 'Gym spotlight: Trainer ' || l_name ||
            ' faced battle ' || p_battle_id || ' in ' || l_tier ||
            ' tier at ' || l_location || '. Integrity pulse reached ' ||
            TO_CHAR(p_score) || ' with triggers [' || p_reasons ||
            '] after a ' || l_result || ' outcome.';
        END IF;

        RETURN 'Trainer ' || l_name || ' battle ' || p_battle_id ||
          ' in tier ' || l_tier || ' at ' || l_location ||
          ' was flagged with integrity score ' || TO_CHAR(p_score) ||
          ' due to reasons [' || p_reasons || '] after a ' || l_result || ' result.';
  END build_narrative;

  PROCEDURE persist_alert(
    p_battle_id    IN NUMBER,
    p_trainer_id   IN NUMBER,
    p_run_id       IN NUMBER,
    p_score        IN NUMBER,
    p_reasons      IN VARCHAR2,
    p_narrative    IN CLOB,
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST'
  ) IS
    l_mode VARCHAR2(20);
  BEGIN
    l_mode := UPPER(NVL(p_narrative_mode, 'ANALYST'));
    IF l_mode NOT IN ('ANALYST', 'DEMO') THEN
      l_mode := 'ANALYST';
    END IF;

    -- One-row insert keeps alert persistence isolated and reusable.
    INSERT INTO integrity_alerts (
      battle_id,
      trainer_id,
      run_id,
      integrity_score,
      reason_codes,
      narrative,
      narrative_mode
    ) VALUES (
      p_battle_id,
      p_trainer_id,
      p_run_id,
      p_score,
      p_reasons,
      p_narrative,
      l_mode
    );
  END persist_alert;

  PROCEDURE run_batch_with_mode(
    p_from_ts        IN TIMESTAMP,
    p_to_ts          IN TIMESTAMP,
    p_rule_version   IN VARCHAR2 DEFAULT 'POC-V1',
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST',
    p_run_id         OUT NUMBER
  ) IS
    -- Run-level state tracked for audit and deterministic replay checks.
    l_run_id NUMBER;
    l_score NUMBER;
    l_reasons VARCHAR2(500);
    l_narrative CLOB;
    l_processed_count NUMBER := 0;
    l_alert_count NUMBER := 0;
    l_mode VARCHAR2(20);
  BEGIN
    l_mode := UPPER(NVL(p_narrative_mode, 'ANALYST'));
    IF l_mode NOT IN ('ANALYST', 'DEMO') THEN
      l_mode := 'ANALYST';
    END IF;

    -- Register run start before processing battles.
    INSERT INTO integrity_run_log (
      from_ts,
      to_ts,
      status_value,
      rule_version
    ) VALUES (
      p_from_ts,
      p_to_ts,
      'RUNNING',
      p_rule_version
    ) RETURNING run_id INTO l_run_id;

    FOR rec IN (
      SELECT b.battle_id, b.trainer_id
      FROM battles b
      WHERE b.battle_ts BETWEEN p_from_ts AND p_to_ts
    ) LOOP
      -- Evaluate each battle independently to keep scoring deterministic.
      l_processed_count := l_processed_count + 1;
      l_score := score_battle(rec.battle_id, p_rule_version);
      IF l_score > 0 THEN
        -- Only persist alerts for non-zero risk to avoid noisy storage.
        l_reasons := reason_codes(rec.battle_id, p_rule_version);
        l_narrative := build_narrative(rec.battle_id, rec.trainer_id, l_score, l_reasons, l_mode);
        persist_alert(rec.battle_id, rec.trainer_id, l_run_id, l_score, l_reasons, l_narrative, l_mode);
        l_alert_count := l_alert_count + 1;
      END IF;
    END LOOP;

    UPDATE integrity_run_log
       SET ended_at = SYSTIMESTAMP,
           status_value = 'SUCCESS',
           processed_count = l_processed_count,
           alert_count = l_alert_count
     WHERE run_id = l_run_id;

    p_run_id := l_run_id;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      -- Mark run failed before propagating error to caller.
      UPDATE integrity_run_log
         SET ended_at = SYSTIMESTAMP,
             status_value = 'FAILED'
       WHERE run_id = l_run_id;
      COMMIT;
      RAISE;
  END run_batch_with_mode;

  PROCEDURE run_batch(
    p_from_ts      IN TIMESTAMP,
    p_to_ts        IN TIMESTAMP,
    p_rule_version IN VARCHAR2 DEFAULT 'POC-V1',
    p_run_id       OUT NUMBER
  ) IS
  BEGIN
    -- Backward-compatible wrapper keeps existing callers unchanged.
    run_batch_with_mode(
      p_from_ts => p_from_ts,
      p_to_ts => p_to_ts,
      p_rule_version => p_rule_version,
      p_narrative_mode => 'ANALYST',
      p_run_id => p_run_id
    );
  END run_batch;
END integrity_engine_pkg;
/
