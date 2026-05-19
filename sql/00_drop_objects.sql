-- Pokemon Gym League Integrity Engine PoC
-- Optional cleanup script for re-runs in the same schema.
--
-- This script is intentionally defensive:
-- 1) It drops only known PoC objects.
-- 2) It orders drops to reduce dependency errors.
-- 3) It ignores failures so local reruns stay resilient.

BEGIN
  -- Collect target objects from the current schema only.
  FOR r IN (
    SELECT object_name, object_type
    FROM user_objects
    WHERE object_type IN ('TABLE', 'VIEW', 'PACKAGE', 'PACKAGE BODY', 'SEQUENCE')
      AND object_name IN (
        'TRAINERS',
        'POKEMON_SPECIES',
        'TRAINER_ROSTERS',
        'MOVES',
        'LEGAL_MOVESETS',
        'ITEMS',
        'BATTLES',
        'BATTLE_EVENTS',
        'LEAGUE_RANKS',
        'INTEGRITY_RULES',
        'INTEGRITY_ALERTS',
        'INTEGRITY_RUN_LOG',
        'BEHAVIOR_SPECS',
        'SPEC_RESULTS',
        'INTEGRITY_ENGINE_PKG',
        'SPEC_RUNNER_PKG'
      )
    ORDER BY CASE object_type
      WHEN 'PACKAGE BODY' THEN 1
      WHEN 'PACKAGE' THEN 2
      WHEN 'VIEW' THEN 3
      WHEN 'TABLE' THEN 4
      WHEN 'SEQUENCE' THEN 5
      ELSE 6
    END
  ) LOOP
    BEGIN
      -- Drop statements are type-specific because Oracle DDL syntax differs per object class.
      IF r.object_type = 'TABLE' THEN
        EXECUTE IMMEDIATE 'DROP TABLE ' || r.object_name || ' CASCADE CONSTRAINTS PURGE';
      ELSIF r.object_type = 'PACKAGE' THEN
        EXECUTE IMMEDIATE 'DROP PACKAGE ' || r.object_name;
      ELSIF r.object_type = 'PACKAGE BODY' THEN
        EXECUTE IMMEDIATE 'DROP PACKAGE BODY ' || r.object_name;
      ELSIF r.object_type = 'VIEW' THEN
        EXECUTE IMMEDIATE 'DROP VIEW ' || r.object_name;
      ELSIF r.object_type = 'SEQUENCE' THEN
        EXECUTE IMMEDIATE 'DROP SEQUENCE ' || r.object_name;
      END IF;
    EXCEPTION
      WHEN OTHERS THEN
        -- Ignore drop errors during cleanup to keep reruns resilient.
        NULL;
    END;
  END LOOP;
END;
/
