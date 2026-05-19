CREATE OR REPLACE PACKAGE integrity_engine_pkg AS
  -- Executes rule evaluation for every battle in the supplied time window.
  -- Returns a run identifier for traceability in integrity_run_log.
  PROCEDURE run_batch(
    p_from_ts      IN TIMESTAMP,
    p_to_ts        IN TIMESTAMP,
    p_rule_version IN VARCHAR2 DEFAULT 'POC-V1',
    p_run_id       OUT NUMBER
  );

  -- Computes weighted integrity score for one battle using active rule logic.
  FUNCTION score_battle(
    p_battle_id     IN NUMBER,
    p_rule_version  IN VARCHAR2 DEFAULT 'POC-V1'
  ) RETURN NUMBER;

  -- Returns a comma-delimited set of triggered reason codes (for example: R1,R4).
  FUNCTION reason_codes(
    p_battle_id     IN NUMBER,
    p_rule_version  IN VARCHAR2 DEFAULT 'POC-V1'
  ) RETURN VARCHAR2;

  -- Produces analyst-facing narrative text that explains why a battle was flagged.
  FUNCTION build_narrative(
    p_battle_id    IN NUMBER,
    p_trainer_id   IN NUMBER,
    p_score        IN NUMBER,
    p_reasons      IN VARCHAR2,
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST'
  ) RETURN CLOB;

  -- Persists a single alert row tied to a run and trainer context.
  PROCEDURE persist_alert(
    p_battle_id    IN NUMBER,
    p_trainer_id   IN NUMBER,
    p_run_id       IN NUMBER,
    p_score        IN NUMBER,
    p_reasons      IN VARCHAR2,
    p_narrative    IN CLOB,
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST'
  );

  -- Executes a batch while selecting narrative style for all generated alerts.
  PROCEDURE run_batch_with_mode(
    p_from_ts        IN TIMESTAMP,
    p_to_ts          IN TIMESTAMP,
    p_rule_version   IN VARCHAR2 DEFAULT 'POC-V1',
    p_narrative_mode IN VARCHAR2 DEFAULT 'ANALYST',
    p_run_id         OUT NUMBER
  );
END integrity_engine_pkg;
/
