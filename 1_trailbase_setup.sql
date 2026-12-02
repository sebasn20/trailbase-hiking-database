DROP DATABASE IF EXISTS trailbase;
CREATE DATABASE trailbase;
USE trailbase;

CREATE TABLE permits (
  permit_id INT AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(100)  NOT NULL,
  issuing_agency VARCHAR(100)  NOT NULL,
  cost DECIMAL(6, 2) NOT NULL
);

CREATE TABLE hikers (
  hiker_id  INT AUTO_INCREMENT PRIMARY KEY,
  username   VARCHAR(50)  NOT NULL UNIQUE,
  `password` VARCHAR(255)  NOT NULL,
  max_elevation_reached DECIMAL(7, 2) NOT NULL,
  total_distance_walked DECIMAL(9, 2) NOT NULL,
  hike_count INT
);

CREATE TABLE conditions (
  condition_id INT AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE parks (
  park_id INT AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(100) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(2) NOT NULL,
  street VARCHAR(200) NOT NULL,
  avg_rating DECIMAL(3, 2),
  `description` TEXT NOT NULL
);

CREATE TABLE species (
  species_id INT AUTO_INCREMENT PRIMARY KEY,
  common_name VARCHAR(100) NOT NULL,
  scientific_name VARCHAR(150) NOT NULL,
  category VARCHAR(10) NOT NULL CHECK (category IN ('Flora', 'Fauna')),
  dangerous BOOLEAN NOT NULL DEFAULT FALSE,
  endangered BOOLEAN NOT NULL DEFAULT FALSE,
  habitat VARCHAR(150) NOT NULL,
  behavior TEXT NOT NULL
);

CREATE TABLE trails (
  trail_id INT AUTO_INCREMENT PRIMARY KEY,
  park_id INT NOT NULL,
  FOREIGN KEY (park_id) REFERENCES parks(park_id),
  `name` VARCHAR(150) NOT NULL,
  trail_type VARCHAR(30) NOT NULL,
  est_time DECIMAL(5, 2) NOT NULL,
  avg_rating DECIMAL(3, 2),
  elevation DECIMAL(7, 2) NOT NULL,
  difficulty VARCHAR(20) NOT NULL,
  access_notes TEXT NOT NULL
);

CREATE TABLE hikes (
  hike_id              INT AUTO_INCREMENT PRIMARY KEY,
  hiker_id             INT NOT NULL,
  date_hiked           DATE NOT NULL,
  miles_covered        DECIMAL(6, 2) NOT NULL,
  rating               INT CHECK (rating BETWEEN 1 AND 5),
  perceived_difficulty VARCHAR(20) DEFAULT 'Moderate',
  comments             TEXT,
  FOREIGN KEY (hiker_id) REFERENCES hikers(hiker_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE park_permits (
  park_id INT NOT NULL,
  permit_id INT NOT NULL,
  PRIMARY KEY(park_id, permit_id),
  FOREIGN KEY (park_id) REFERENCES parks(park_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  FOREIGN KEY (permit_id) REFERENCES permits(permit_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE trail_conditions (
  condition_id INT NOT NULL,
  trail_id INT NOT NULL,
  PRIMARY KEY(trail_id, condition_id),
  FOREIGN KEY (trail_id) REFERENCES trails(trail_id)
  ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (condition_id) REFERENCES conditions(condition_id)
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE hike_trails (
  hike_id INT NOT NULL,
  trail_order INT NOT NULL,
  PRIMARY KEY (hike_id, trail_order),
  trail_id INT NOT NULL,
  FOREIGN KEY (hike_id) REFERENCES hikes(hike_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (trail_id) REFERENCES trails(trail_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE sightings (
  sighting_id INT AUTO_INCREMENT PRIMARY KEY,
  hike_id INT NOT NULL,
  species_id INT NOT NULL,
  FOREIGN KEY (hike_id) REFERENCES hikes(hike_id),
  FOREIGN KEY (species_id) REFERENCES species(species_id),
  notes TEXT
);


-- Change log written by the triggers in 3_triggers.sql: one row each time a hike is
-- inserted, has its rating changed, or is deleted.
CREATE TABLE audit_log (
  log_id INT AUTO_INCREMENT PRIMARY KEY,
  table_name VARCHAR(50) NOT NULL,
  action VARCHAR(10) NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),
  record_id INT NOT NULL,
  old_value TEXT,
  new_value TEXT,
  changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Copy of every hike that has been deleted, written by the DELETE trigger in 3_triggers.sql.
-- It has no foreign keys on purpose, so archived rows survive after the original hike is gone.
CREATE TABLE hikes_archive (
  hike_id INT PRIMARY KEY,
  hiker_id INT NOT NULL,
  date_hiked DATE NOT NULL,
  miles_covered DECIMAL(6, 2) NOT NULL,
  rating INT,
  perceived_difficulty VARCHAR(20),
  comments TEXT,
  archived_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
