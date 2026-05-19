-- PostgreSQL demo queries for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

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

SELECT
  a.reason_codes,
  COUNT(*) AS total_alerts
FROM integrity_alerts a
GROUP BY a.reason_codes
ORDER BY total_alerts DESC;

SELECT
  b.league_tier,
  COUNT(a.alert_id) AS total_alerts,
  ROUND(AVG(a.integrity_score), 2) AS avg_integrity_score
FROM integrity_alerts a
JOIN battles b ON b.battle_id = a.battle_id
GROUP BY b.league_tier
ORDER BY avg_integrity_score DESC;

SELECT
  a.alert_id,
  a.created_at,
  t.trainer_name,
  a.integrity_score,
  a.reason_codes,
  LEFT(a.narrative, 400) AS narrative_preview
FROM integrity_alerts a
JOIN trainers t ON t.trainer_id = a.trainer_id
ORDER BY a.created_at DESC;

SELECT
  sr.status_value,
  COUNT(*) AS total_specs
FROM spec_results sr
GROUP BY sr.status_value
ORDER BY total_specs DESC;
