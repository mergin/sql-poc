-- PostgreSQL integrity engine functions for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

CREATE OR REPLACE FUNCTION evaluate_rules(
  p_battle_id BIGINT,
  p_rule_version TEXT DEFAULT 'POC-V1'
)
RETURNS TABLE (r1 INT, r2 INT, r3 INT, r4 INT, r5 INT, r6 INT)
LANGUAGE plpgsql
AS $$
DECLARE
  l_trainer_id BIGINT;
  l_opponent_id BIGINT;
  l_battle_ts TIMESTAMP;
  l_location TEXT;
  l_prev_location TEXT;
  l_prev_ts TIMESTAMP;
  l_cnt BIGINT;
  l_team_signature TEXT;
BEGIN
  r1 := 0; r2 := 0; r3 := 0; r4 := 0; r5 := 0; r6 := 0;

  SELECT b.trainer_id, b.opponent_id, b.battle_ts, b.battle_location
    INTO l_trainer_id, l_opponent_id, l_battle_ts, l_location
    FROM battles b
   WHERE b.battle_id = p_battle_id;

  IF l_trainer_id IS NULL THEN
    RETURN;
  END IF;

  SELECT COUNT(*)
    INTO l_cnt
    FROM (
      SELECT e.event_id
      FROM battle_events e
      JOIN battles b ON b.battle_id = e.battle_id
      LEFT JOIN trainer_rosters tr ON tr.trainer_id = b.trainer_id
      LEFT JOIN legal_movesets lm
        ON lm.species_id = tr.species_id
       AND lm.move_id = e.move_id
       AND lm.game_version = p_rule_version
       AND lm.legal_flag = 'Y'
      WHERE e.battle_id = p_battle_id
        AND e.move_id IS NOT NULL
      GROUP BY e.event_id
      HAVING COUNT(lm.move_id) = 0
    ) q;

  IF l_cnt > 0 THEN r1 := 1; END IF;

  SELECT COUNT(*)
    INTO l_cnt
    FROM battles b
   WHERE b.trainer_id = l_trainer_id
     AND b.result_value = 'WIN'
     AND b.battle_ts BETWEEN l_battle_ts - INTERVAL '20 minutes' AND l_battle_ts;

  IF l_cnt >= 3 THEN r2 := 1; END IF;

  SELECT string_agg(tr.species_id::text, ',' ORDER BY tr.species_id)
    INTO l_team_signature
    FROM trainer_rosters tr
   WHERE tr.trainer_id = l_trainer_id;

  SELECT COUNT(*)
    INTO l_cnt
    FROM (
      SELECT tr2.trainer_id,
             string_agg(tr2.species_id::text, ',' ORDER BY tr2.species_id) AS team_signature
        FROM trainer_rosters tr2
       GROUP BY tr2.trainer_id
    ) teams
   WHERE teams.team_signature = l_team_signature;

  IF l_cnt > 1 THEN r3 := 1; END IF;

  SELECT COUNT(*)
    INTO l_cnt
    FROM battle_events e
    JOIN items i ON i.item_id = e.item_id
   WHERE e.battle_id = p_battle_id
     AND i.rarity = 'RARE';

  IF l_cnt >= 2 THEN r4 := 1; END IF;

  SELECT b1.battle_location, b1.battle_ts
    INTO l_prev_location, l_prev_ts
    FROM battles b1
   WHERE b1.trainer_id = l_trainer_id
     AND b1.battle_ts < l_battle_ts
   ORDER BY b1.battle_ts DESC
   LIMIT 1;

  IF l_prev_location IS NOT NULL
     AND l_prev_location <> l_location
     AND l_battle_ts - l_prev_ts <= INTERVAL '15 minutes' THEN
    r5 := 1;
  END IF;

  SELECT COUNT(*)
    INTO l_cnt
    FROM battles b
   WHERE b.trainer_id = l_trainer_id
     AND b.opponent_id = l_opponent_id
     AND b.battle_ts BETWEEN l_battle_ts - INTERVAL '1 day' AND l_battle_ts;

  IF l_cnt >= 3 THEN r6 := 1; END IF;
END;
$$;

CREATE OR REPLACE FUNCTION score_battle(
  p_battle_id BIGINT,
  p_rule_version TEXT DEFAULT 'POC-V1'
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
  l_r1 INT;
  l_r2 INT;
  l_r3 INT;
  l_r4 INT;
  l_r5 INT;
  l_r6 INT;
  l_score NUMERIC := 0;
BEGIN
  SELECT r1, r2, r3, r4, r5, r6
    INTO l_r1, l_r2, l_r3, l_r4, l_r5, l_r6
    FROM evaluate_rules(p_battle_id, p_rule_version);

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
END;
$$;

CREATE OR REPLACE FUNCTION reason_codes(
  p_battle_id BIGINT,
  p_rule_version TEXT DEFAULT 'POC-V1'
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  l_r1 INT;
  l_r2 INT;
  l_r3 INT;
  l_r4 INT;
  l_r5 INT;
  l_r6 INT;
  l_reasons TEXT := '';
BEGIN
  SELECT r1, r2, r3, r4, r5, r6
    INTO l_r1, l_r2, l_r3, l_r4, l_r5, l_r6
    FROM evaluate_rules(p_battle_id, p_rule_version);

  IF l_r1 = 1 THEN l_reasons := l_reasons || ',R1'; END IF;
  IF l_r2 = 1 THEN l_reasons := l_reasons || ',R2'; END IF;
  IF l_r3 = 1 THEN l_reasons := l_reasons || ',R3'; END IF;
  IF l_r4 = 1 THEN l_reasons := l_reasons || ',R4'; END IF;
  IF l_r5 = 1 THEN l_reasons := l_reasons || ',R5'; END IF;
  IF l_r6 = 1 THEN l_reasons := l_reasons || ',R6'; END IF;

  l_reasons := ltrim(l_reasons, ',');
  RETURN COALESCE(NULLIF(l_reasons, ''), 'NONE');
END;
$$;

CREATE OR REPLACE FUNCTION build_narrative(
  p_battle_id BIGINT,
  p_trainer_id BIGINT,
  p_score NUMERIC,
  p_reasons TEXT
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
  l_name TEXT;
  l_result TEXT;
  l_tier TEXT;
  l_location TEXT;
BEGIN
  SELECT t.trainer_name, b.result_value, b.league_tier, b.battle_location
    INTO l_name, l_result, l_tier, l_location
    FROM trainers t
    JOIN battles b ON b.trainer_id = t.trainer_id
   WHERE t.trainer_id = p_trainer_id
     AND b.battle_id = p_battle_id;

  RETURN 'Trainer ' || l_name || ' battle ' || p_battle_id ||
         ' in tier ' || l_tier || ' at ' || l_location ||
         ' was flagged with integrity score ' || p_score ||
         ' due to reasons [' || p_reasons || '] after a ' || l_result || ' result.';
END;
$$;

CREATE OR REPLACE FUNCTION persist_alert(
  p_battle_id BIGINT,
  p_trainer_id BIGINT,
  p_run_id BIGINT,
  p_score NUMERIC,
  p_reasons TEXT,
  p_narrative TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
  INSERT INTO integrity_alerts (
    battle_id,
    trainer_id,
    run_id,
    integrity_score,
    reason_codes,
    narrative
  ) VALUES (
    p_battle_id,
    p_trainer_id,
    p_run_id,
    p_score,
    p_reasons,
    p_narrative
  );
END;
$$;

CREATE OR REPLACE FUNCTION run_batch(
  p_from_ts TIMESTAMP,
  p_to_ts TIMESTAMP,
  p_rule_version TEXT DEFAULT 'POC-V1'
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
  l_run_id BIGINT;
  l_score NUMERIC;
  l_reasons TEXT;
  l_narrative TEXT;
  l_processed_count INTEGER := 0;
  l_alert_count INTEGER := 0;
  rec RECORD;
BEGIN
  INSERT INTO integrity_run_log (from_ts, to_ts, status_value, rule_version)
  VALUES (p_from_ts, p_to_ts, 'RUNNING', p_rule_version)
  RETURNING run_id INTO l_run_id;

  FOR rec IN
    SELECT b.battle_id, b.trainer_id
    FROM battles b
    WHERE b.battle_ts BETWEEN p_from_ts AND p_to_ts
  LOOP
    l_processed_count := l_processed_count + 1;
    l_score := score_battle(rec.battle_id, p_rule_version);
    IF l_score > 0 THEN
      l_reasons := reason_codes(rec.battle_id, p_rule_version);
      l_narrative := build_narrative(rec.battle_id, rec.trainer_id, l_score, l_reasons);
      PERFORM persist_alert(rec.battle_id, rec.trainer_id, l_run_id, l_score, l_reasons, l_narrative);
      l_alert_count := l_alert_count + 1;
    END IF;
  END LOOP;

  UPDATE integrity_run_log
     SET ended_at = now(),
         status_value = 'SUCCESS',
         processed_count = l_processed_count,
         alert_count = l_alert_count
   WHERE run_id = l_run_id;

  RETURN l_run_id;
EXCEPTION
  WHEN OTHERS THEN
    UPDATE integrity_run_log
       SET ended_at = now(),
           status_value = 'FAILED'
     WHERE run_id = l_run_id;
    RAISE;
END;
$$;
