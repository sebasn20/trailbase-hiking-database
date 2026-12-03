-- Triggers, stored procedure, and view for TrailBase.
-- Run after 1_trailbase_setup.sql and 2_data_population.sql.
USE trailbase;

DROP TRIGGER IF EXISTS trg_hikes_after_insert;
DROP TRIGGER IF EXISTS trg_hikes_after_update;
DROP TRIGGER IF EXISTS trg_hikes_before_delete;
DROP PROCEDURE IF EXISTS sp_hiker_recap;
DROP VIEW IF EXISTS vw_hiker_profiles;

DELIMITER $$

-- INSERT trigger: after a hike is added, update the hiker's hike count and total miles, and log it.
CREATE TRIGGER trg_hikes_after_insert
AFTER INSERT ON hikes
FOR EACH ROW
BEGIN
  UPDATE hikers
     SET hike_count = IFNULL(hike_count, 0) + 1,
         total_distance_walked = total_distance_walked + NEW.miles_covered
   WHERE hiker_id = NEW.hiker_id;

  INSERT INTO audit_log (table_name, action, record_id, old_value, new_value)
  VALUES ('hikes', 'INSERT', NEW.hike_id, NULL,
          CONCAT('hiker_id=', NEW.hiker_id, ', miles=', NEW.miles_covered));
END$$

-- UPDATE trigger: log rating changes and adjust the hiker's total miles if the miles changed.
CREATE TRIGGER trg_hikes_after_update
AFTER UPDATE ON hikes
FOR EACH ROW
BEGIN
  IF NOT (OLD.rating <=> NEW.rating) THEN
    INSERT INTO audit_log (table_name, action, record_id, old_value, new_value)
    VALUES ('hikes', 'UPDATE', NEW.hike_id,
            CONCAT('rating=', IFNULL(OLD.rating, 'none')),
            CONCAT('rating=', IFNULL(NEW.rating, 'none')));
  END IF;

  IF OLD.miles_covered <> NEW.miles_covered THEN
    UPDATE hikers
       SET total_distance_walked =
           total_distance_walked - OLD.miles_covered + NEW.miles_covered
     WHERE hiker_id = NEW.hiker_id;
  END IF;
END$$

-- DELETE trigger: before a hike is deleted, archive it, update the hiker's totals, and log it.
CREATE TRIGGER trg_hikes_before_delete
BEFORE DELETE ON hikes
FOR EACH ROW
BEGIN
  INSERT INTO hikes_archive
    (hike_id, hiker_id, date_hiked, miles_covered, rating, perceived_difficulty, comments)
  VALUES
    (OLD.hike_id, OLD.hiker_id, OLD.date_hiked, OLD.miles_covered, OLD.rating,
     OLD.perceived_difficulty, OLD.comments);

  UPDATE hikers
     SET hike_count = IFNULL(hike_count, 0) - 1,
         total_distance_walked = total_distance_walked - OLD.miles_covered
   WHERE hiker_id = OLD.hiker_id;

  INSERT INTO audit_log (table_name, action, record_id, old_value, new_value)
  VALUES ('hikes', 'DELETE', OLD.hike_id,
          CONCAT('hiker_id=', OLD.hiker_id, ', miles=', OLD.miles_covered), NULL);
END$$

-- Stored procedure: yearly recap for one hiker.
-- Inputs: p_hiker_id (hiker to summarize), p_year (year to summarize).
-- Returns four result sets: totals, hardest trail, most-visited park, wildlife spotted.
CREATE PROCEDURE sp_hiker_recap(IN p_hiker_id INT, IN p_year INT)
BEGIN
  -- Totals for the year
  SELECT hk.username,
         p_year AS recap_year,
         COUNT(h.hike_id) AS hikes_logged,
         COALESCE(SUM(h.miles_covered), 0) AS total_miles,
         ROUND(AVG(h.rating), 2) AS avg_rating
  FROM hikers hk
  LEFT JOIN hikes h ON h.hiker_id = hk.hiker_id AND YEAR(h.date_hiked) = p_year
  WHERE hk.hiker_id = p_hiker_id
  GROUP BY hk.hiker_id, hk.username;

  -- Hardest trail (most elevation gain)
  SELECT CONCAT(t.name, ' - ', p.name, ' (', p.state, ')') AS hardest_trail,
         t.elevation AS elevation_gain,
         t.difficulty
  FROM hikes h
  JOIN hike_trails ht ON ht.hike_id = h.hike_id
  JOIN trails t ON t.trail_id = ht.trail_id
  JOIN parks p ON p.park_id = t.park_id
  WHERE h.hiker_id = p_hiker_id AND YEAR(h.date_hiked) = p_year
  ORDER BY t.elevation DESC, t.name
  LIMIT 1;

  -- Most-visited park
  SELECT p.name AS top_park,
         p.state,
         COUNT(DISTINCT h.hike_id) AS hikes_there
  FROM hikes h
  JOIN hike_trails ht ON ht.hike_id = h.hike_id
  JOIN trails t ON t.trail_id = ht.trail_id
  JOIN parks p ON p.park_id = t.park_id
  WHERE h.hiker_id = p_hiker_id AND YEAR(h.date_hiked) = p_year
  GROUP BY p.park_id, p.name, p.state
  ORDER BY hikes_there DESC, p.name
  LIMIT 1;

  -- Wildlife and plants spotted
  SELECT COUNT(s.sighting_id) AS total_sightings,
         COUNT(DISTINCT sp.species_id) AS different_species,
         COALESCE(SUM(sp.dangerous), 0) AS dangerous_sightings
  FROM hikes h
  JOIN sightings s ON s.hike_id = h.hike_id
  JOIN species sp ON sp.species_id = s.species_id
  WHERE h.hiker_id = p_hiker_id AND YEAR(h.date_hiked) = p_year;
END$$

DELIMITER ;

-- View: one row per hiker (including hikers with no hikes) with their stats,
-- average rating given, and last hike date. The password column is left out.
CREATE VIEW vw_hiker_profiles AS
SELECT hk.hiker_id,
       hk.username,
       hk.hike_count,
       hk.total_distance_walked,
       hk.max_elevation_reached,
       ROUND(AVG(h.rating), 2) AS avg_rating_given,
       MAX(h.date_hiked) AS last_hike_date
FROM hikers hk
LEFT JOIN hikes h ON h.hiker_id = hk.hiker_id
GROUP BY hk.hiker_id, hk.username, hk.hike_count, hk.total_distance_walked, hk.max_elevation_reached;

-- Demo: triggers (hiker 1). Changes are rolled back at the end.
START TRANSACTION;

SELECT hiker_id, username, hike_count, total_distance_walked FROM hikers WHERE hiker_id = 1;

-- Insert a hike: hike_count +1, miles +3.50, audit row added
INSERT INTO hikes (hiker_id, date_hiked, miles_covered, rating, perceived_difficulty, comments)
VALUES (1, '2026-09-05', 3.50, 4, 'Easy', 'Demo hike');
SET @demo_hike_id = LAST_INSERT_ID();
SELECT hiker_id, username, hike_count, total_distance_walked FROM hikers WHERE hiker_id = 1;
SELECT table_name, action, record_id, old_value, new_value FROM audit_log ORDER BY log_id;

-- Change rating and miles: miles +1.50, rating change logged
UPDATE hikes SET rating = 2, miles_covered = 5.00 WHERE hike_id = @demo_hike_id;
SELECT hiker_id, username, hike_count, total_distance_walked FROM hikers WHERE hiker_id = 1;
SELECT table_name, action, record_id, old_value, new_value FROM audit_log ORDER BY log_id;

-- Delete the hike: totals go back, hike is archived and logged
DELETE FROM hikes WHERE hike_id = @demo_hike_id;
SELECT hiker_id, username, hike_count, total_distance_walked FROM hikers WHERE hiker_id = 1;
SELECT hike_id, hiker_id, miles_covered, rating, comments FROM hikes_archive;
SELECT table_name, action, record_id, old_value, new_value FROM audit_log ORDER BY log_id;

ROLLBACK;

-- Demo: stored procedure
CALL sp_hiker_recap(4, 2025);
CALL sp_hiker_recap(12, 2025);
CALL sp_hiker_recap(1, 2024);   -- no hikes that year

-- Demo: view
SELECT * FROM vw_hiker_profiles ORDER BY total_distance_walked DESC LIMIT 5;

SELECT username, avg_rating_given, last_hike_date
FROM vw_hiker_profiles
WHERE avg_rating_given < 4
ORDER BY last_hike_date DESC;
