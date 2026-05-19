-- Pokemon Gym League Integrity Engine PoC
-- Seed data for local testing

-- ============================================================================
-- Base master data
-- ============================================================================
-- Trainers model the player population used in battles.

INSERT INTO trainers (trainer_name, home_region) VALUES ('Aster', 'Kanto');
INSERT INTO trainers (trainer_name, home_region) VALUES ('Brock', 'Johto');
INSERT INTO trainers (trainer_name, home_region) VALUES ('Cynthia', 'Sinnoh');
INSERT INTO trainers (trainer_name, home_region) VALUES ('Drake', 'Hoenn');

INSERT INTO pokemon_species (species_name, type_primary, type_secondary) VALUES ('Pikachu', 'Electric', NULL);
INSERT INTO pokemon_species (species_name, type_primary, type_secondary) VALUES ('Charizard', 'Fire', 'Flying');
INSERT INTO pokemon_species (species_name, type_primary, type_secondary) VALUES ('Gengar', 'Ghost', 'Poison');
INSERT INTO pokemon_species (species_name, type_primary, type_secondary) VALUES ('Blastoise', 'Water', NULL);

-- Move catalog includes both legal and intentionally problematic options.

INSERT INTO moves (move_name, move_type, power_value) VALUES ('Thunderbolt', 'Electric', 90);
INSERT INTO moves (move_name, move_type, power_value) VALUES ('Flamethrower', 'Fire', 90);
INSERT INTO moves (move_name, move_type, power_value) VALUES ('Shadow Ball', 'Ghost', 80);
INSERT INTO moves (move_name, move_type, power_value) VALUES ('Hydro Pump', 'Water', 110);

-- Pikachu legal: Thunderbolt; Hydro Pump is intentionally illegal for scenario testing.
INSERT INTO legal_movesets (species_id, move_id, legal_flag, game_version)
SELECT s.species_id, m.move_id, 'Y', 'POC-V1'
FROM pokemon_species s
JOIN moves m ON m.move_name = 'Thunderbolt'
WHERE s.species_name = 'Pikachu';

INSERT INTO legal_movesets (species_id, move_id, legal_flag, game_version)
SELECT s.species_id, m.move_id, 'Y', 'POC-V1'
FROM pokemon_species s
JOIN moves m ON m.move_name = 'Flamethrower'
WHERE s.species_name = 'Charizard';

INSERT INTO legal_movesets (species_id, move_id, legal_flag, game_version)
SELECT s.species_id, m.move_id, 'Y', 'POC-V1'
FROM pokemon_species s
JOIN moves m ON m.move_name = 'Shadow Ball'
WHERE s.species_name = 'Gengar';

INSERT INTO items (item_name, rarity, is_consumable) VALUES ('Max Potion', 'UNCOMMON', 'Y');
INSERT INTO items (item_name, rarity, is_consumable) VALUES ('Master Orb', 'RARE', 'N');

-- ============================================================================
-- Integrity rule catalog
-- ============================================================================
-- Weights are consumed by design docs and can be externalized later.

INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R1', 'Impossible Moveset', 40, 'Y', 'POC-V1');
INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R2', 'Win Streak Spike', 20, 'Y', 'POC-V1');
INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R3', 'Team Clone Pattern', 15, 'Y', 'POC-V1');
INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R4', 'Item Abuse Burst', 10, 'Y', 'POC-V1');
INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R5', 'Region Jump Improbability', 15, 'Y', 'POC-V1');
INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES ('R6', 'Repeated Mirror Match Pattern', 10, 'Y', 'POC-V1');

-- Rosters. Trainer 1 and trainer 2 intentionally share a clone signature for R3 tests.
INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
SELECT 1, s.species_id, 50
FROM pokemon_species s
WHERE s.species_name IN ('Pikachu', 'Charizard', 'Gengar');

INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
SELECT 2, s.species_id, 50
FROM pokemon_species s
WHERE s.species_name IN ('Pikachu', 'Charizard', 'Gengar');

INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
SELECT 3, s.species_id, 50
FROM pokemon_species s
WHERE s.species_name IN ('Blastoise', 'Charizard');

INSERT INTO trainer_rosters (trainer_id, species_id, level_value)
SELECT 4, s.species_id, 50
FROM pokemon_species s
WHERE s.species_name IN ('Gengar', 'Blastoise');

-- ============================================================================
-- Battle timeline crafted to trigger several rules
-- ============================================================================
-- These wins inside a short interval help exercise streak and region-jump logic.

INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
VALUES (1, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '10' MINUTE, 'WIN', 'Kanto-City-A');

INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
VALUES (1, 3, 'GREAT', SYSTIMESTAMP - INTERVAL '8' MINUTE, 'WIN', 'Johto-City-B');

INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
VALUES (1, 4, 'GREAT', SYSTIMESTAMP - INTERVAL '6' MINUTE, 'WIN', 'Sinnoh-City-C');

-- Mirror pairing frequency and win streak support.
INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
VALUES (1, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '5' MINUTE, 'WIN', 'Sinnoh-City-C');

INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location)
VALUES (1, 2, 'GREAT', SYSTIMESTAMP - INTERVAL '4' MINUTE, 'WIN', 'Sinnoh-City-C');

-- Illegal move event for SCN-001 style testing (Pikachu using Hydro Pump).
INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 1, 'TRAINER', 1, m.move_id, NULL, 80, b.battle_ts + INTERVAL '15' SECOND
FROM battles b
JOIN moves m ON m.move_name = 'Hydro Pump'
WHERE b.trainer_id = 1
  AND b.battle_ts = (SELECT MAX(b2.battle_ts) FROM battles b2 WHERE b2.trainer_id = 1);

-- Rare item burst on latest battle for trainer 1 (R4).
INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 2, 'TRAINER', 1, NULL, i.item_id, 0, b.battle_ts + INTERVAL '20' SECOND
FROM battles b
JOIN items i ON i.item_name = 'Master Orb'
WHERE b.battle_id = (SELECT MAX(b2.battle_id) FROM battles b2 WHERE b2.trainer_id = 1);

INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 3, 'TRAINER', 1, NULL, i.item_id, 0, b.battle_ts + INTERVAL '25' SECOND
FROM battles b
JOIN items i ON i.item_name = 'Master Orb'
WHERE b.battle_id = (SELECT MAX(b2.battle_id) FROM battles b2 WHERE b2.trainer_id = 1);

-- Behavior specs with minimal JSON contracts for spec_runner_pkg.
-- ============================================================================
-- SSD behavior specifications consumed by spec_runner_pkg
-- ============================================================================
-- Scenario 1: ensure illegal move path creates an alert with R1.
INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
VALUES (
  'core',
  '{"trainer_id":1}',
  '{"window_hours":24}',
  '{"expect_alert":1,"expected_reason":"R1","min_score":40}',
  1,
  'Y'
);

-- Scenario 2: ensure streak behavior contributes R2.
INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
VALUES (
  'core',
  '{"trainer_id":1}',
  '{"window_hours":24}',
  '{"expect_alert":1,"expected_reason":"R2","min_score":20}',
  2,
  'Y'
);

-- Scenario 3: negative expectation for a cleaner trainer profile.
INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag)
VALUES (
  'core',
  '{"trainer_id":3}',
  '{"window_hours":24}',
  '{"expect_alert":0}',
  3,
  'Y'
);

-- Commit all seed and spec rows as one consistent baseline dataset.
COMMIT;
