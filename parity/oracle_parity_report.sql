-- Oracle parity report for migration tracking

SET PAGESIZE 200
SET LINESIZE 200
SET FEEDBACK ON
SET SERVEROUTPUT ON

PROMPT === Oracle parity: global metrics ===
SELECT 'alerts_total' AS metric, TO_CHAR(COUNT(*)) AS metric_value
FROM integrity_alerts
UNION ALL
SELECT 'alerts_avg_score', TO_CHAR(ROUND(AVG(integrity_score), 2))
FROM integrity_alerts
UNION ALL
SELECT 'alerts_max_score', TO_CHAR(MAX(integrity_score))
FROM integrity_alerts
UNION ALL
SELECT 'runs_total', TO_CHAR(COUNT(*))
FROM integrity_run_log
UNION ALL
SELECT 'spec_pass_total', TO_CHAR(COUNT(*))
FROM spec_results WHERE status_value = 'PASS'
UNION ALL
SELECT 'spec_fail_total', TO_CHAR(COUNT(*))
FROM spec_results WHERE status_value = 'FAIL';

PROMPT === Oracle parity: reason distribution ===
SELECT reason_codes, COUNT(*) AS total_alerts
FROM integrity_alerts
GROUP BY reason_codes
ORDER BY reason_codes;

PROMPT === Oracle parity: trainer risk distribution ===
SELECT trainer_id,
       COUNT(*) AS alert_count,
       ROUND(AVG(integrity_score), 2) AS avg_score,
       MAX(integrity_score) AS max_score
FROM integrity_alerts
GROUP BY trainer_id
ORDER BY trainer_id;

PROMPT === Oracle parity: latest run status ===
SELECT run_id, status_value, processed_count, alert_count, rule_version
FROM integrity_run_log
WHERE run_id = (SELECT MAX(run_id) FROM integrity_run_log);
