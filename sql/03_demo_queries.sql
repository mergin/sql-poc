-- Pokemon Gym League Integrity Engine PoC
-- Demo leaderboard and explainability queries

-- These queries are meant for analyst walkthroughs after running the full pipeline.
-- They intentionally prioritize readability over micro-optimizations.

-- 1) Top suspicious trainers by average integrity score
-- Helps identify accounts with persistent high-risk behavior.
SELECT
  t.trainer_id,
  t.trainer_name,
  COUNT(a.alert_id) AS total_alerts,
  ROUND(AVG(a.integrity_score), 2) AS avg_integrity_score,
  MAX(a.integrity_score) AS max_integrity_score
FROM integrity_alerts a
JOIN trainers t ON t.trainer_id = a.trainer_id
GROUP BY t.trainer_id, t.trainer_name
ORDER BY avg_integrity_score DESC, total_alerts DESC;

-- 2) Top triggered reason code combinations
-- Useful for understanding whether a small set of patterns dominates alerts.
SELECT
  a.reason_codes,
  COUNT(*) AS total_alerts
FROM integrity_alerts a
GROUP BY a.reason_codes
ORDER BY total_alerts DESC;

-- 3) Integrity pressure by league tier
-- Compares risk concentration across competition bands.
SELECT
  b.league_tier,
  COUNT(a.alert_id) AS total_alerts,
  ROUND(AVG(a.integrity_score), 2) AS avg_integrity_score
FROM integrity_alerts a
JOIN battles b ON b.battle_id = a.battle_id
GROUP BY b.league_tier
ORDER BY avg_integrity_score DESC;

-- 4) Most recent narrative feed for analysts
-- DBMS_LOB.SUBSTR truncates CLOB narratives for readable console output.
SELECT
  a.alert_id,
  a.created_at,
  t.trainer_name,
  a.integrity_score,
  a.reason_codes,
  DBMS_LOB.SUBSTR(a.narrative, 400, 1) AS narrative_preview
FROM integrity_alerts a
JOIN trainers t ON t.trainer_id = a.trainer_id
ORDER BY a.created_at DESC;

-- 5) Spec execution quality summary
-- Quick health check to confirm scenario suite stability.
SELECT
  sr.status_value,
  COUNT(*) AS total_specs
FROM spec_results sr
GROUP BY sr.status_value
ORDER BY total_specs DESC;
