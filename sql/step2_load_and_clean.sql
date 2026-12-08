-- ============================================================================
--  Creatind f1_analytics, Load 14 CSVs, Remove 2025-2026 & Clean in SQL
-- ============================================================================



SELECT VERSION();
SET GLOBAL local_infile = 1;
SHOW GLOBAL VARIABLES LIKE 'local_infile';

DROP DATABASE IF EXISTS f1_analytics;
CREATE DATABASE f1_analytics
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE f1_analytics;

CREATE TABLE seasons (
    `year` SMALLINT UNSIGNED NOT NULL,
    url VARCHAR(255) NOT NULL,
    PRIMARY KEY (`year`)
) ENGINE=InnoDB;

CREATE TABLE circuits (
    circuitId SMALLINT UNSIGNED NOT NULL,
    circuitRef VARCHAR(64) NOT NULL,
    name VARCHAR(128) NOT NULL,
    location VARCHAR(64) NOT NULL,
    country VARCHAR(64) NOT NULL,
    lat DECIMAL(9,6) NOT NULL,
    lng DECIMAL(9,6) NOT NULL,
    alt SMALLINT NOT NULL,
    url VARCHAR(255) NOT NULL,
    PRIMARY KEY (circuitId),
    UNIQUE KEY uq_circuits_ref (circuitRef)
) ENGINE=InnoDB;


CREATE TABLE constructors (
    constructorId SMALLINT UNSIGNED NOT NULL,
    constructorRef VARCHAR(64) NOT NULL,
    name VARCHAR(100) NOT NULL,
    nationality VARCHAR(64) NOT NULL,
    url VARCHAR(255) NOT NULL,
    PRIMARY KEY (constructorId),
    UNIQUE KEY uq_constructors_ref (constructorRef)
) ENGINE=InnoDB;

CREATE TABLE drivers (
    driverId SMALLINT UNSIGNED NOT NULL,
    driverRef VARCHAR(64) NOT NULL,
    number TINYINT UNSIGNED NULL,
    code CHAR(3) NULL,
    forename VARCHAR(64) NOT NULL,
    surname VARCHAR(64) NOT NULL,
    dob DATE NULL,
    nationality VARCHAR(64) NULL,
    url VARCHAR(255) NULL,
    PRIMARY KEY (driverId),
    UNIQUE KEY uq_drivers_ref (driverRef)
) ENGINE=InnoDB;


CREATE TABLE status (
    statusId SMALLINT UNSIGNED NOT NULL,
    status VARCHAR(64) NOT NULL,
    PRIMARY KEY (statusId),
    UNIQUE KEY uq_status_text (status)
) ENGINE=InnoDB;


CREATE TABLE races (
    raceId SMALLINT UNSIGNED NOT NULL,
    `year` SMALLINT UNSIGNED NOT NULL,
    round TINYINT UNSIGNED NOT NULL,
    circuitId SMALLINT UNSIGNED NOT NULL,
    name VARCHAR(100) NOT NULL,
    `date` DATE NOT NULL,
    `time` TIME NULL,
    url VARCHAR(255) NOT NULL,
    fp1_date DATE NULL,
    fp1_time TIME NULL,
    fp2_date DATE NULL,
    fp2_time TIME NULL,
    fp3_date DATE NULL,
    fp3_time TIME NULL,
    quali_date DATE NOT NULL,
    quali_time TIME NULL,
    sprint_date DATE NULL,
    sprint_time TIME NULL,
    PRIMARY KEY (raceId),
    UNIQUE KEY uq_races_year_round (`year`, round),
    KEY idx_races_circuit (circuitId)
) ENGINE=InnoDB;


CREATE TABLE results (
    resultId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    number SMALLINT UNSIGNED NULL,
    grid TINYINT UNSIGNED NOT NULL,
    position TINYINT UNSIGNED NULL,
    positionText VARCHAR(8) NOT NULL,
    positionOrder TINYINT UNSIGNED NOT NULL,
    points DECIMAL(6,2) NOT NULL,
    laps SMALLINT UNSIGNED NOT NULL,
    `time` VARCHAR(32) NULL,
    milliseconds INT UNSIGNED NULL,
    fastestLap TINYINT UNSIGNED NULL,
    `rank` TINYINT UNSIGNED NULL,
    fastestLapTime VARCHAR(16) NULL,
    fastestLapSpeed DECIMAL(7,3) NULL,
    statusId SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (resultId),
    KEY idx_results_race_driver (raceId, driverId),
    KEY idx_results_constructor (constructorId),
    KEY idx_results_status (statusId)
) ENGINE=InnoDB;

CREATE TABLE sprint_results (
    resultId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    number SMALLINT UNSIGNED NOT NULL,
    grid TINYINT UNSIGNED NOT NULL,
    position TINYINT UNSIGNED NULL,
    positionText VARCHAR(8) NOT NULL,
    positionOrder TINYINT UNSIGNED NOT NULL,
    points DECIMAL(6,2) NOT NULL,
    laps TINYINT UNSIGNED NOT NULL,
    `time` VARCHAR(32) NULL,
    milliseconds INT UNSIGNED NULL,
    fastestLap TINYINT UNSIGNED NULL,
    fastestLapTime VARCHAR(16) NULL,
    statusId SMALLINT UNSIGNED NOT NULL,
    PRIMARY KEY (resultId),
    UNIQUE KEY uq_sprint_race_driver (raceId, driverId)
) ENGINE=InnoDB;



CREATE TABLE qualifying (
    qualifyId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    number SMALLINT UNSIGNED NOT NULL,
    position TINYINT UNSIGNED NULL,
    q1 VARCHAR(16) NULL,
    q2 VARCHAR(16) NULL,
    q3 VARCHAR(16) NULL,
    PRIMARY KEY (qualifyId),
    UNIQUE KEY uq_qualifying_race_driver (raceId, driverId)
) ENGINE=InnoDB;

CREATE TABLE lap_times (
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    lap TINYINT UNSIGNED NOT NULL,
    position TINYINT UNSIGNED NULL,
    `time` VARCHAR(16) NOT NULL,
    milliseconds INT UNSIGNED NOT NULL,
    PRIMARY KEY (raceId, driverId, lap)
) ENGINE=InnoDB;


CREATE TABLE pit_stops (
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    stop TINYINT UNSIGNED NOT NULL,
    lap TINYINT UNSIGNED NOT NULL,
    `time` TIME NOT NULL,
    duration VARCHAR(16) NOT NULL,
    milliseconds INT UNSIGNED NOT NULL,
    PRIMARY KEY (raceId, driverId, stop)
) ENGINE=InnoDB;


CREATE TABLE driver_standings (
    driverStandingsId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    points DECIMAL(8,2) NOT NULL,
    position TINYINT UNSIGNED NULL,
    positionText VARCHAR(8) NOT NULL,
    wins TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (driverStandingsId),
    UNIQUE KEY uq_ds_race_driver (raceId, driverId)
) ENGINE=InnoDB;



CREATE TABLE constructor_standings (
    constructorStandingsId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    points DECIMAL(8,2) NOT NULL,
    position TINYINT UNSIGNED NULL,
    positionText VARCHAR(8) NOT NULL,
    wins TINYINT UNSIGNED NOT NULL,
    PRIMARY KEY (constructorStandingsId),
    UNIQUE KEY uq_cs_race_constructor (raceId, constructorId)
) ENGINE=InnoDB;



CREATE TABLE constructor_results (
    constructorResultsId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    points DECIMAL(6,2) NOT NULL,
    status VARCHAR(4) NULL,
    PRIMARY KEY (constructorResultsId),
    UNIQUE KEY uq_cr_race_constructor (raceId, constructorId)
) ENGINE=InnoDB;


-- Bulk load all 14 CSVs (LF line endings, empty strings mapped to NULL)
LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/seasons.csv'
INTO TABLE seasons FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES (`year`, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/circuits.csv'
INTO TABLE circuits FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES (circuitId, circuitRef, name, location, country, lat, lng, alt, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/constructors.csv'
INTO TABLE constructors FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES (constructorId, constructorRef, name, nationality, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/drivers.csv'
INTO TABLE drivers FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(driverId, driverRef, @number, @code, forename, surname, @dob, @nationality, @url)
SET number = NULLIF(@number, ''), code = NULLIF(@code, ''),
    dob = NULLIF(@dob, ''), nationality = NULLIF(@nationality, ''), url = NULLIF(@url, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/status.csv'
INTO TABLE status FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES (statusId, status);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/races.csv'
INTO TABLE races FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(raceId, `year`, round, circuitId, name, `date`, @time, url,
 @fp1_date, @fp1_time, @fp2_date, @fp2_time, @fp3_date, @fp3_time,
 quali_date, @quali_time, @sprint_date, @sprint_time)
SET `time` = NULLIF(@time, ''), fp1_date = NULLIF(@fp1_date, ''), fp1_time = NULLIF(@fp1_time, ''),
    fp2_date = NULLIF(@fp2_date, ''), fp2_time = NULLIF(@fp2_time, ''),
    fp3_date = NULLIF(@fp3_date, ''), fp3_time = NULLIF(@fp3_time, ''),
    quali_time = NULLIF(@quali_time, ''), sprint_date = NULLIF(@sprint_date, ''), sprint_time = NULLIF(@sprint_time, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/results.csv'
INTO TABLE results FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(resultId, raceId, driverId, constructorId, @number, grid, @position, positionText,
 positionOrder, points, laps, @time, @milliseconds, @fastestLap, @rank,
 @fastestLapTime, @fastestLapSpeed, statusId)
SET number = NULLIF(@number, ''), position = NULLIF(@position, ''),
    `time` = NULLIF(@time, ''), milliseconds = NULLIF(@milliseconds, ''),
    fastestLap = NULLIF(@fastestLap, ''), `rank` = NULLIF(@rank, ''),
    fastestLapTime = NULLIF(@fastestLapTime, ''), fastestLapSpeed = NULLIF(@fastestLapSpeed, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/sprint_results.csv'
INTO TABLE sprint_results FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(resultId, raceId, driverId, constructorId, number, grid, @position, positionText,
 positionOrder, points, laps, @time, @milliseconds, @fastestLap, @fastestLapTime, statusId)
SET position = NULLIF(@position, ''), `time` = NULLIF(@time, ''), milliseconds = NULLIF(@milliseconds, ''),
    fastestLap = NULLIF(@fastestLap, ''), fastestLapTime = NULLIF(@fastestLapTime, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/qualifying.csv'
INTO TABLE qualifying FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(qualifyId, raceId, driverId, constructorId, number, @position, @q1, @q2, @q3)
SET position = NULLIF(@position, ''), q1 = NULLIF(@q1, ''), q2 = NULLIF(@q2, ''), q3 = NULLIF(@q3, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/lap_times.csv'
INTO TABLE lap_times FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(raceId, driverId, lap, @position, `time`, milliseconds)
SET position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/pit_stops.csv'
INTO TABLE pit_stops FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(raceId, driverId, stop, lap, `time`, duration, milliseconds);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/driver_standings.csv'
INTO TABLE driver_standings FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(driverStandingsId, raceId, driverId, points, @position, positionText, wins)
SET position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/constructor_standings.csv'
INTO TABLE constructor_standings FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(constructorStandingsId, raceId, constructorId, points, @position, positionText, wins)
SET position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/constructor_results.csv'
INTO TABLE constructor_results FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(constructorResultsId, raceId, constructorId, points, @status)
SET status = NULLIF(@status, '');

-- 3. Remove ALL 2025-2026 records (raceId > 1125) and unused 2025-2026 dimensions
SET SQL_SAFE_UPDATES = 0;

DELETE FROM lap_times             WHERE raceId > 1125;
DELETE FROM pit_stops             WHERE raceId > 1125;
DELETE FROM qualifying            WHERE raceId > 1125;
DELETE FROM sprint_results        WHERE raceId > 1125;
DELETE FROM results               WHERE raceId > 1125;
DELETE FROM driver_standings      WHERE raceId > 1125;
DELETE FROM constructor_standings WHERE raceId > 1125;
DELETE FROM constructor_results   WHERE raceId > 1125;
DELETE FROM races                 WHERE `year` >= 2025;
DELETE FROM seasons               WHERE `year` >= 2025;
DELETE FROM drivers               WHERE driverId > 861;
DELETE FROM constructors          WHERE constructorId > 211;
DELETE FROM circuits              WHERE circuitId > 77;

-- 4. Clean data anomalies & add derived analytical columns
-- 4a. Fix malformed "+-8:13.256" interval on Lando Norris (2024 Austrian GP)
UPDATE results SET `time` = '-8:13.256' WHERE `time` LIKE '+-%';

-- 4b. Flag 1950-1964 shared-car drives (89 duplicate raceId+driverId pairs)

ALTER TABLE results ADD COLUMN is_shared_drive TINYINT(1) NOT NULL DEFAULT 0;

UPDATE results r
JOIN (
    SELECT raceId, driverId
    FROM results
    GROUP BY raceId, driverId
    HAVING COUNT(*) > 1
) sd ON r.raceId = sd.raceId AND r.driverId = sd.driverId
SET r.is_shared_drive = 1;

-- 4c. Standardize pit_stops mixed durations & flag red-flag stops (>120s)
ALTER TABLE pit_stops
    ADD COLUMN duration_sec DECIMAL(10,3) NULL,
    ADD COLUMN is_red_flag_stop TINYINT(1) NOT NULL DEFAULT 0;
    
UPDATE pit_stops
SET duration_sec = ROUND(milliseconds / 1000.0, 3),
    is_red_flag_stop = CASE WHEN milliseconds > 120000 THEN 1 ELSE 0 END;
    
ALTER TABLE pit_stops MODIFY COLUMN duration_sec DECIMAL(10,3) NOT NULL;


-- 4d. Normalize driverRef casing, upgrade http -> https, tighten NOT NULL constraints

UPDATE drivers
SET driverRef = LOWER(driverRef),
    url = REPLACE(url, 'http://', 'https://');
    
ALTER TABLE drivers
    MODIFY dob DATE NOT NULL,
    MODIFY nationality VARCHAR(64) NOT NULL,
    MODIFY url VARCHAR(255) NOT NULL;

SET SQL_SAFE_UPDATES = 1;


-- 5. Enforce all 24 Foreign Key constraints
ALTER TABLE races
    ADD CONSTRAINT fk_races_season FOREIGN KEY (`year`) REFERENCES seasons (`year`),
    ADD CONSTRAINT fk_races_circuit FOREIGN KEY (circuitId) REFERENCES circuits (circuitId);

ALTER TABLE results
    ADD CONSTRAINT fk_results_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_results_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    ADD CONSTRAINT fk_results_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    ADD CONSTRAINT fk_results_status FOREIGN KEY (statusId) REFERENCES status (statusId);

ALTER TABLE sprint_results
    ADD CONSTRAINT fk_sprint_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_sprint_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    ADD CONSTRAINT fk_sprint_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    ADD CONSTRAINT fk_sprint_status FOREIGN KEY (statusId) REFERENCES status (statusId);

ALTER TABLE qualifying
    ADD CONSTRAINT fk_qualifying_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_qualifying_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    ADD CONSTRAINT fk_qualifying_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId);

ALTER TABLE lap_times
    ADD CONSTRAINT fk_laptimes_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_laptimes_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId);

ALTER TABLE pit_stops
    ADD CONSTRAINT fk_pitstops_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_pitstops_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId);

ALTER TABLE driver_standings
    ADD CONSTRAINT fk_ds_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_ds_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId);

ALTER TABLE constructor_standings
    ADD CONSTRAINT fk_cs_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_cs_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId);

ALTER TABLE constructor_results
    ADD CONSTRAINT fk_cr_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    ADD CONSTRAINT fk_cr_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId);

SELECT 'seasons'               AS table_name, COUNT(*) AS row_count, 75     AS expected FROM seasons
UNION ALL SELECT 'circuits',              COUNT(*), 77     FROM circuits
UNION ALL SELECT 'constructors',          COUNT(*), 203    FROM constructors
UNION ALL SELECT 'drivers',               COUNT(*), 814    FROM drivers
UNION ALL SELECT 'status',                COUNT(*), 136    FROM status
UNION ALL SELECT 'races',                 COUNT(*), 1125   FROM races
UNION ALL SELECT 'results',               COUNT(*), 25394  FROM results
UNION ALL SELECT 'sprint_results',        COUNT(*), 360    FROM sprint_results
UNION ALL SELECT 'qualifying',            COUNT(*), 10494  FROM qualifying
UNION ALL SELECT 'lap_times',             COUNT(*), 589097 FROM lap_times
UNION ALL SELECT 'pit_stops',             COUNT(*), 11371  FROM pit_stops
UNION ALL SELECT 'driver_standings',      COUNT(*), 34122  FROM driver_standings
UNION ALL SELECT 'constructor_standings', COUNT(*), 13241  FROM constructor_standings
UNION ALL SELECT 'constructor_results',   COUNT(*), 12105  FROM constructor_results;



