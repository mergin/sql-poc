-- PostgreSQL parity report for migration tracking

SET search_path TO pg_poc;

\echo === PostgreSQL parity: global metrics ===
SELECT 'alerts_total' AS metric, COUNT(*)::text AS metric_value
FROM integrity_alerts
UNION ALL
SELECT 'alerts_avg_score', ROUND(AVG(integrity_score), 2)::text
FROM integrity_alerts
UNION ALL
SELECT 'alerts_max_score', MAX(integrity_score)::text
FROM integrity_alerts
UNION ALL
SELECT 'runs_total', COUNT(*)::text
FROM integrity_run_log
UNION ALL
SELECT 'spec_pass_total', COUNT(*)::text
FROM spec_results WHERE status_value = 'PASS'
UNION ALL
SELECT 'spec_fail_total', COUNT(*)::text
FROM spec_results WHERE status_value = 'FAIL';

\echo === PostgreSQL parity: reason distribution ===
SELECT reason_codes, COUNT(*) AS total_alerts
FROM integrity_alerts
GROUP BY reason_codes
ORDER BY reason_codes;

\echo === PostgreSQL parity: trainer risk distribution ===
SELECT trainer_id,
       COUNT(*) AS alert_count,
       ROUND(AVG(integrity_score), 2) AS avg_score,
       MAX(integrity_score) AS max_score
FROM integrity_alerts
GROUP BY trainer_id
ORDER BY trainer_id;

\echo === PostgreSQL parity: latest run status ===
SELECT run_id, status_value, processed_count, alert_count, rule_version
FROM integrity_run_log
WHERE run_id = (SELECT MAX(run_id) FROM integrity_run_log);
