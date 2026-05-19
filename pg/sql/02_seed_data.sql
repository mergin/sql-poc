-- PostgreSQL seed data for Pokemon Gym League Integrity Engine PoC

SET search_path TO pg_poc;

INSERT INTO trainers (trainer_name, home_region) VALUES
  ('Aster', 'Kanto'),
  ('Brock', 'Johto'),
  ('Cynthia', 'Sinnoh'),
  ('Drake', 'Hoenn');

INSERT INTO pokemon_species (species_name, type_primary, type_secondary) VALUES
  ('Pikachu', 'Electric', NULL),
  ('Charizard', 'Fire', 'Flying'),
  ('Gengar', 'Ghost', 'Poison'),
  ('Blastoise', 'Water', NULL);

INSERT INTO moves (move_name, move_type, power_value) VALUES
  ('Thunderbolt', 'Electric', 90),
  ('Flamethrower', 'Fire', 90),
  ('Shadow Ball', 'Ghost', 80),
  ('Hydro Pump', 'Water', 110);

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

INSERT INTO items (item_name, rarity, is_consumable) VALUES
  ('Max Potion', 'UNCOMMON', 'Y'),
  ('Master Orb', 'RARE', 'N');

INSERT INTO integrity_rules (rule_id, rule_name, severity_weight, enabled_flag, rule_version) VALUES
  ('R1', 'Impossible Moveset', 40, 'Y', 'POC-V1'),
  ('R2', 'Win Streak Spike', 20, 'Y', 'POC-V1'),
  ('R3', 'Team Clone Pattern', 15, 'Y', 'POC-V1'),
  ('R4', 'Item Abuse Burst', 10, 'Y', 'POC-V1'),
  ('R5', 'Region Jump Improbability', 15, 'Y', 'POC-V1'),
  ('R6', 'Repeated Mirror Match Pattern', 10, 'Y', 'POC-V1');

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

INSERT INTO battles (trainer_id, opponent_id, league_tier, battle_ts, result_value, battle_location) VALUES
  (1, 2, 'GREAT', now() - INTERVAL '10 minutes', 'WIN', 'Kanto-City-A'),
  (1, 3, 'GREAT', now() - INTERVAL '8 minutes', 'WIN', 'Johto-City-B'),
  (1, 4, 'GREAT', now() - INTERVAL '6 minutes', 'WIN', 'Sinnoh-City-C'),
  (1, 2, 'GREAT', now() - INTERVAL '5 minutes', 'WIN', 'Sinnoh-City-C'),
  (1, 2, 'GREAT', now() - INTERVAL '4 minutes', 'WIN', 'Sinnoh-City-C');

INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 1, 'TRAINER', 1, m.move_id, NULL, 80, b.battle_ts + INTERVAL '15 seconds'
FROM battles b
JOIN moves m ON m.move_name = 'Hydro Pump'
WHERE b.trainer_id = 1
  AND b.battle_ts = (SELECT MAX(b2.battle_ts) FROM battles b2 WHERE b2.trainer_id = 1);

INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 2, 'TRAINER', 1, NULL, i.item_id, 0, b.battle_ts + INTERVAL '20 seconds'
FROM battles b
JOIN items i ON i.item_name = 'Master Orb'
WHERE b.battle_id = (SELECT MAX(b2.battle_id) FROM battles b2 WHERE b2.trainer_id = 1);

INSERT INTO battle_events (battle_id, turn_no, actor_type, actor_id, move_id, item_id, damage, event_ts)
SELECT b.battle_id, 3, 'TRAINER', 1, NULL, i.item_id, 0, b.battle_ts + INTERVAL '25 seconds'
FROM battles b
JOIN items i ON i.item_name = 'Master Orb'
WHERE b.battle_id = (SELECT MAX(b2.battle_id) FROM battles b2 WHERE b2.trainer_id = 1);

INSERT INTO behavior_specs (suite_name, given_json, when_json, then_json, priority, active_flag) VALUES
  ('core', '{"trainer_id":1}'::jsonb, '{"window_hours":24}'::jsonb, '{"expect_alert":1,"expected_reason":"R1","min_score":40}'::jsonb, 1, 'Y'),
  ('core', '{"trainer_id":1}'::jsonb, '{"window_hours":24}'::jsonb, '{"expect_alert":1,"expected_reason":"R2","min_score":20}'::jsonb, 2, 'Y'),
  ('core', '{"trainer_id":3}'::jsonb, '{"window_hours":24}'::jsonb, '{"expect_alert":0}'::jsonb, 3, 'Y');
