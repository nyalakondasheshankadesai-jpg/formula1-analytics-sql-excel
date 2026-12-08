USE f1_analytics;

-- Q1: Top 15 All-Time Drivers by Wins & Win Efficiency (min 50 entries)
SELECT
    driver_name, driver_nationality,
    COUNT(*) AS race_entries, SUM(is_win) AS wins, SUM(is_podium) AS podiums, SUM(is_pole) AS poles,
    ROUND(100.0 * SUM(is_win) / COUNT(*), 2) AS win_pct,
    ROUND(100.0 * SUM(is_podium) / COUNT(*), 2) AS podium_pct
FROM vw_race_results_enriched
GROUP BY driverId, driver_name, driver_nationality
HAVING COUNT(*) >= 50
ORDER BY wins DESC, win_pct DESC
LIMIT 15;

-- Q2: Top 3 Constructors per F1 Era (CTEs + Window Functions)
WITH era_wins AS (
    SELECT f1_era, constructor_name, SUM(is_win) AS wins, SUM(points) AS total_points
    FROM vw_race_results_enriched
    GROUP BY f1_era, constructor_name
),
ranked_era AS (
    SELECT
        f1_era, constructor_name, wins, total_points,
        ROUND(100.0 * wins / NULLIF(SUM(wins) OVER (PARTITION BY f1_era), 0), 2) AS era_win_share_pct,
        DENSE_RANK() OVER (PARTITION BY f1_era ORDER BY wins DESC, total_points DESC) AS era_rank
    FROM era_wins
    WHERE wins > 0
)
SELECT f1_era, constructor_name, wins, total_points, era_win_share_pct, era_rank
FROM ranked_era
WHERE era_rank <= 3
ORDER BY f1_era, era_rank;

-- Q3: Reliability Evolution Across 75 Years (by Decade)
SELECT
    decade,
    COUNT(*) AS total_entries,
    ROUND(100.0 * SUM(CASE WHEN status_category IN ('Finished','Lapped') THEN 1 ELSE 0 END) / COUNT(*), 2) AS classified_pct,
    ROUND(100.0 * SUM(CASE WHEN status_category = 'Mechanical / Technical' THEN 1 ELSE 0 END) / COUNT(*), 2) AS mechanical_dnf_pct,
    ROUND(100.0 * SUM(CASE WHEN status_category = 'Accident / Incident' THEN 1 ELSE 0 END) / COUNT(*), 2) AS incident_dnf_pct
FROM vw_race_results_enriched
GROUP BY decade
ORDER BY decade;

-- Q4: Best "Sunday Chargers" (Highest Avg Grid-to-Finish Gain, min 50 classified starts)
SELECT
    driver_name,
    COUNT(*) AS classified_starts,
    ROUND(AVG(grid), 2) AS avg_grid,
    ROUND(AVG(finish_position), 2) AS avg_finish,
    ROUND(AVG(grid_gain), 2) AS avg_positions_gained
FROM vw_race_results_enriched
WHERE grid > 0 AND finish_position IS NOT NULL
GROUP BY driverId, driver_name
HAVING COUNT(*) >= 50
ORDER BY avg_positions_gained DESC
LIMIT 15;

-- Q5: Teammate Qualifying & Points Battle (2014-2024)
WITH teammate_stats AS (
    SELECT
        season_year, constructor_name, driver_name,
        SUM(race_points) AS season_points,
        ROUND(AVG(quali_position), 2) AS avg_quali_pos,
        COUNT(*) AS races_qualified
    FROM vw_qualifying_and_pace_summary
    WHERE season_year >= 2014 AND quali_position IS NOT NULL
    GROUP BY season_year, constructor_name, driver_name
    HAVING COUNT(*) >= 10
)
SELECT
    season_year, constructor_name, driver_name, season_points, avg_quali_pos,
    RANK() OVER (PARTITION BY season_year, constructor_name ORDER BY season_points DESC) AS team_points_rank
FROM teammate_stats
ORDER BY season_year DESC, constructor_name, team_points_rank;

-- Q6: Fastest Pit-Stop Crews by Season (2011-2024, excluding red-flag stops)
SELECT
    season_year, constructor_name,
    COUNT(*) AS clean_stops,
    ROUND(AVG(duration_sec), 3) AS avg_pit_sec,
    ROUND(MIN(duration_sec), 3) AS fastest_pit_sec,
    DENSE_RANK() OVER (PARTITION BY season_year ORDER BY AVG(duration_sec) ASC) AS team_speed_rank
FROM vw_pit_stop_strategy
WHERE is_red_flag_stop = 0 AND constructor_name IS NOT NULL
GROUP BY season_year, constructor_name
HAVING COUNT(*) >= 20
ORDER BY season_year DESC, team_speed_rank ASC;

-- Q7: Circuit Difficulty & Overtaking Profile (min 15 races hosted)
SELECT
    circuit_name, circuit_country,
    COUNT(DISTINCT raceId) AS races_hosted,
    ROUND(100.0 * SUM(CASE WHEN status_category NOT IN ('Finished','Lapped') THEN 1 ELSE 0 END) / COUNT(*), 2) AS dnf_rate_pct,
    ROUND(AVG(grid_gain), 2) AS avg_grid_gain,
    ROUND(100.0 * SUM(CASE WHEN grid = 1 AND finish_position = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(is_pole), 0), 2) AS pole_to_win_pct
FROM vw_race_results_enriched
GROUP BY circuitId, circuit_name, circuit_country
HAVING COUNT(DISTINCT raceId) >= 15
ORDER BY dnf_rate_pct DESC;

-- Q8: Round-by-Round Championship Battle (2021 Title Fight)
SELECT
    r.round, r.name AS grand_prix,
    CONCAT(d.forename, ' ', d.surname) AS driver_name,
    ds.points AS cumulative_points, ds.wins AS cumulative_wins, ds.position AS standing_pos
FROM driver_standings ds
JOIN races r ON ds.raceId = r.raceId
JOIN drivers d ON ds.driverId = d.driverId
WHERE r.`year` = 2021
  AND d.driverRef IN ('max_verstappen', 'hamilton')
ORDER BY r.round, ds.position;