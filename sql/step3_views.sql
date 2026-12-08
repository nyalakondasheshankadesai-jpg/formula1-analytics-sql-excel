USE f1_analytics;

-- View 1: Enriched Race Results (25,394 rows - 1950 to 2024)

CREATE OR REPLACE VIEW vw_race_results_enriched AS
SELECT
    res.resultId,
    res.raceId,
    r.`year` AS season_year,
    CONCAT(FLOOR(r.`year` / 10) * 10, 's') AS decade,
    CASE
        WHEN r.`year` BETWEEN 1950 AND 1969 THEN '1950-1969 Classic'
        WHEN r.`year` BETWEEN 1970 AND 1989 THEN '1970-1989 Turbo/Aero'
        WHEN r.`year` BETWEEN 1990 AND 2008 THEN '1990-2008 V10/V8'
        WHEN r.`year` BETWEEN 2009 AND 2013 THEN '2009-2013 KERS'
        WHEN r.`year` BETWEEN 2014 AND 2021 THEN '2014-2021 Turbo-Hybrid'
        ELSE '2022-2024 Ground-Effect'
    END AS f1_era,
    r.round,
    r.name AS grand_prix,
    r.`date` AS race_date,
    c.circuitId,
    c.name AS circuit_name,
    c.location AS circuit_location,
    c.country AS circuit_country,
    d.driverId,
    CONCAT(d.forename, ' ', d.surname) AS driver_name,
    d.nationality AS driver_nationality,
    con.constructorId,
    con.name AS constructor_name,
    con.nationality AS constructor_nationality,
    res.grid,
    res.position AS finish_position,
    res.positionText,
    res.positionOrder,
    res.points,
    res.laps,
    res.milliseconds AS race_time_ms,
    res.fastestLap,
    res.`rank` AS fastest_lap_rank,
    res.fastestLapTime,
    res.fastestLapSpeed,
    s.status AS finish_status,
    CASE
        WHEN s.status = 'Finished' THEN 'Finished'
        WHEN s.status LIKE '+% Lap%' OR s.status = 'Lapped' THEN 'Lapped'
        WHEN s.status IN ('Accident','Collision','Spun off','Fatal accident','Collision damage','Damage','Debris')
            THEN 'Accident / Incident'
        WHEN s.status IN ('Disqualified','Excluded','Underweight','Withdrew','Did not start','Not restarted',
                          'Not classified','Safety','Safety concerns','Physical','Driver unwell','Injury',
                          'Eye injury','Injured','Illness')
            THEN 'DSQ / Withdrawn / DNS'
        ELSE 'Mechanical / Technical'
    END AS status_category,
    CASE WHEN res.position = 1 THEN 1 ELSE 0 END AS is_win,
    CASE WHEN res.position IN (1, 2, 3) THEN 1 ELSE 0 END AS is_podium,
    CASE WHEN res.grid = 1 THEN 1 ELSE 0 END AS is_pole,
    CASE WHEN res.points > 0 THEN 1 ELSE 0 END AS is_points_finish,
    CASE WHEN res.grid > 0 AND res.position IS NOT NULL
         THEN CAST(res.grid AS SIGNED) - CAST(res.position AS SIGNED)
         ELSE NULL
    END AS grid_gain,
    res.is_shared_drive
FROM results res
JOIN races r ON res.raceId = r.raceId
JOIN circuits c ON r.circuitId = c.circuitId
JOIN drivers d ON res.driverId = d.driverId
JOIN constructors con ON res.constructorId = con.constructorId
JOIN status s ON res.statusId = s.statusId;

-- View 2: Season-by-Driver Championship & Performance Summary
CREATE OR REPLACE VIEW vw_season_driver_summary AS
WITH final_races AS (
    SELECT `year`, MAX(round) AS max_round
    FROM races
    GROUP BY `year`
),
final_standings AS (
    SELECT r.`year` AS season_year, ds.driverId, ds.points AS champ_points,
           ds.position AS champ_position, ds.wins AS champ_wins
    FROM driver_standings ds
    JOIN races r ON ds.raceId = r.raceId
    JOIN final_races fr ON r.`year` = fr.`year` AND r.round = fr.max_round
),
driver_season_agg AS (
    SELECT
        season_year, decade, f1_era, driverId, driver_name, driver_nationality,
        COUNT(*) AS race_entries,
        SUM(is_win) AS wins,
        SUM(is_podium) AS podiums,
        SUM(is_pole) AS poles,
        SUM(CASE WHEN status_category IN ('Finished', 'Lapped') THEN 1 ELSE 0 END) AS classified_finishes,
        SUM(CASE WHEN status_category = 'Mechanical / Technical' THEN 1 ELSE 0 END) AS mechanical_dnfs,
        SUM(points) AS race_points_sum
    FROM vw_race_results_enriched
    GROUP BY season_year, decade, f1_era, driverId, driver_name, driver_nationality
)
SELECT
    a.season_year, a.decade, a.f1_era, a.driverId, a.driver_name, a.driver_nationality,
    a.race_entries, a.wins, a.podiums, a.poles, a.classified_finishes, a.mechanical_dnfs,
    COALESCE(fs.champ_points, a.race_points_sum) AS season_points,
    fs.champ_position,
    ROUND(100.0 * a.wins / NULLIF(a.race_entries, 0), 2) AS win_rate_pct,
    ROUND(100.0 * a.podiums / NULLIF(a.race_entries, 0), 2) AS podium_rate_pct,
    DENSE_RANK() OVER (
        PARTITION BY a.season_year
        ORDER BY COALESCE(fs.champ_points, a.race_points_sum) DESC, a.wins DESC
    ) AS computed_season_rank,
    LAG(COALESCE(fs.champ_points, a.race_points_sum)) OVER (
        PARTITION BY a.driverId ORDER BY a.season_year
    ) AS prev_season_points,
    COALESCE(fs.champ_points, a.race_points_sum) - LAG(COALESCE(fs.champ_points, a.race_points_sum)) OVER (
        PARTITION BY a.driverId ORDER BY a.season_year
    ) AS yoy_points_delta
FROM driver_season_agg a
LEFT JOIN final_standings fs
  ON a.season_year = fs.season_year AND a.driverId = fs.driverId;

-- View 3: Season-by-Constructor Championship & Reliability Summary
CREATE OR REPLACE VIEW vw_season_constructor_summary AS
WITH final_races AS (
    SELECT `year`, MAX(round) AS max_round
    FROM races
    GROUP BY `year`
),
final_cs AS (
    SELECT r.`year` AS season_year, cs.constructorId, cs.points AS champ_points,
           cs.position AS champ_position
    FROM constructor_standings cs
    JOIN races r ON cs.raceId = r.raceId
    JOIN final_races fr ON r.`year` = fr.`year` AND r.round = fr.max_round
),
con_season_agg AS (
    SELECT
        season_year, decade, f1_era, constructorId, constructor_name, constructor_nationality,
        COUNT(*) AS car_entries,
        SUM(is_win) AS wins,
        SUM(is_podium) AS podiums,
        SUM(is_pole) AS poles,
        SUM(CASE WHEN status_category IN ('Finished', 'Lapped') THEN 1 ELSE 0 END) AS classified_finishes,
        SUM(CASE WHEN status_category = 'Mechanical / Technical' THEN 1 ELSE 0 END) AS mechanical_dnfs,
        SUM(points) AS race_points_sum
    FROM vw_race_results_enriched
    GROUP BY season_year, decade, f1_era, constructorId, constructor_name, constructor_nationality
)
SELECT
    a.season_year, a.decade, a.f1_era, a.constructorId, a.constructor_name, a.constructor_nationality,
    a.car_entries, a.wins, a.podiums, a.poles, a.classified_finishes, a.mechanical_dnfs,
    ROUND(100.0 * a.classified_finishes / NULLIF(a.car_entries, 0), 2) AS finish_rate_pct,
    ROUND(100.0 * a.mechanical_dnfs / NULLIF(a.car_entries, 0), 2) AS mechanical_dnf_rate_pct,
    COALESCE(fcs.champ_points, a.race_points_sum) AS season_points,
    fcs.champ_position
FROM con_season_agg a
LEFT JOIN final_cs fcs
  ON a.season_year = fcs.season_year AND a.constructorId = fcs.constructorId;

-- View 4: Pit Stop Strategy (11,371 rows - 2011 to 2024)

CREATE OR REPLACE VIEW vw_pit_stop_strategy AS
SELECT
    ps.raceId,
    r.`year` AS season_year,
    CASE
        WHEN r.`year` BETWEEN 2009 AND 2013 THEN '2009-2013 KERS'
        WHEN r.`year` BETWEEN 2014 AND 2021 THEN '2014-2021 Turbo-Hybrid'
        ELSE '2022-2024 Ground-Effect'
    END AS f1_era,
    r.round,
    r.name AS grand_prix,
    c.name AS circuit_name,
    c.country AS circuit_country,
    ps.driverId,
    CONCAT(d.forename, ' ', d.surname) AS driver_name,
    con.name AS constructor_name,
    ps.stop AS stop_number,
    ps.lap,
    ps.`time` AS pit_time_of_day,
    ps.milliseconds AS duration_ms,
    ps.duration_sec,
    ps.is_red_flag_stop,
    res.position AS final_position,
    CASE WHEN res.position = 1 THEN 1 ELSE 0 END AS is_race_winner,
    ROUND(AVG(CASE WHEN ps.is_red_flag_stop = 0 THEN ps.duration_sec END) OVER (
        PARTITION BY ps.raceId
    ), 3) AS race_avg_clean_pit_sec
FROM pit_stops ps
JOIN races r ON ps.raceId = r.raceId
JOIN circuits c ON r.circuitId = c.circuitId
JOIN drivers d ON ps.driverId = d.driverId
LEFT JOIN results res ON ps.raceId = res.raceId AND ps.driverId = res.driverId AND res.is_shared_drive = 0
LEFT JOIN constructors con ON res.constructorId = con.constructorId;

-- View 5: Qualifying, Sprint & Lap-Pace Summary (10,494 rows - 1994 to 2024)

CREATE OR REPLACE VIEW vw_qualifying_and_pace_summary AS
WITH lap_agg AS (
    SELECT
        raceId,
        driverId,
        COUNT(*) AS laps_timed,
        ROUND(MIN(milliseconds) / 1000.0, 3) AS best_lap_sec,
        ROUND(AVG(milliseconds) / 1000.0, 3) AS avg_lap_sec,
        ROUND(STDDEV_SAMP(milliseconds) / 1000.0, 3) AS lap_time_stddev_sec
    FROM lap_times
    GROUP BY raceId, driverId
)
SELECT
    q.qualifyId,
    q.raceId,
    r.`year` AS season_year,
    CASE
        WHEN r.`year` BETWEEN 1990 AND 2008 THEN '1990-2008 V10/V8'
        WHEN r.`year` BETWEEN 2009 AND 2013 THEN '2009-2013 KERS'
        WHEN r.`year` BETWEEN 2014 AND 2021 THEN '2014-2021 Turbo-Hybrid'
        ELSE '2022-2024 Ground-Effect'
    END AS f1_era,
    r.round,
    r.name AS grand_prix,
    c.name AS circuit_name,
    c.country AS circuit_country,
    q.driverId,
    CONCAT(d.forename, ' ', d.surname) AS driver_name,
    con.name AS constructor_name,
    q.position AS quali_position,
    q.q1, q.q2, q.q3,
    res.grid AS race_grid,
    res.position AS race_finish_position,
    res.points AS race_points,
    sr.position AS sprint_finish_position,
    sr.points AS sprint_points,
    la.laps_timed,
    la.best_lap_sec,
    la.avg_lap_sec,
    la.lap_time_stddev_sec
FROM qualifying q
JOIN races r ON q.raceId = r.raceId
JOIN circuits c ON r.circuitId = c.circuitId
JOIN drivers d ON q.driverId = d.driverId
JOIN constructors con ON q.constructorId = con.constructorId
LEFT JOIN results res ON q.raceId = res.raceId AND q.driverId = res.driverId AND res.is_shared_drive = 0
LEFT JOIN sprint_results sr ON q.raceId = sr.raceId AND q.driverId = sr.driverId
LEFT JOIN lap_agg la ON q.raceId = la.raceId AND q.driverId = la.driverId;

-- Verify all 5 views return exact expected row counts

SELECT 'vw_race_results_enriched'       AS view_name, COUNT(*) AS row_count FROM vw_race_results_enriched
UNION ALL SELECT 'vw_season_driver_summary',      COUNT(*) FROM vw_season_driver_summary
UNION ALL SELECT 'vw_season_constructor_summary', COUNT(*) FROM vw_season_constructor_summary
UNION ALL SELECT 'vw_pit_stop_strategy',          COUNT(*) FROM vw_pit_stop_strategy
UNION ALL SELECT 'vw_qualifying_and_pace_summary',COUNT(*) FROM vw_qualifying_and_pace_summary;