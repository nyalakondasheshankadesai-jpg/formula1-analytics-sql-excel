# Data Dictionary — F1 Analytics (1950–2024)

## 1. MySQL Database Tables (`f1_analytics`, 14 Tables / 698,614 Rows)

| Table | Rows | Primary Key | Key Columns & Cleaning Applied |
| --- | ---: | --- | --- |
| `seasons` | 75 | `year` | `year` (`1950–2024`), `url` |
| `circuits` | 77 | `circuitId` | `circuitRef`, `name`, `location`, `country`, `lat`, `lng`, `alt`, `url` (pruned `circuitId > 77`) |
| `constructors` | 203 | `constructorId` | `constructorRef`, `name`, `nationality`, `url` (pruned `constructorId > 211`) |
| `drivers` | 814 | `driverId` | `driverRef` (lowercased), `number`, `code`, `forename`, `surname`, `dob` (`NOT NULL`), `nationality`, `url` (`https://`, pruned `driverId > 861`) |
| `status` | 136 | `statusId` | `statusId`, `status` |
| `races` | 1,125 | `raceId` | `year`, `round`, `circuitId`, `name`, `date`, `time`, session dates/times (`quali_date` `NOT NULL`) |
| `results` | 25,394 | `resultId` | Fixed `"+-8:13.256"` → `"-8:13.256"`, added `is_shared_drive` (`1` for 1950–1964 car-sharing entries) |
| `sprint_results` | 360 | `resultId` | Sprint results (`2021–2024`, 18 sprint races) |
| `qualifying` | 10,494 | `qualifyId` | `q1`, `q2`, `q3`, `position` (`1994–2024`) |
| `lap_times` | 589,097 | `(raceId, driverId, lap)` | `position` (`NULL`-able), `time`, `milliseconds` (`1996–2024`) |
| `pit_stops` | 11,371 | `(raceId, driverId, stop)` | Added `duration_sec` (`ROUND(milliseconds/1000, 3)`) & `is_red_flag_stop` (`milliseconds > 120000`) (`2011–2024`) |
| `driver_standings` | 34,122 | `driverStandingsId` | `points`, `position`, `positionText`, `wins` |
| `constructor_standings` | 13,241 | `constructorStandingsId` | `points`, `position`, `positionText`, `wins` (`1958–2024`) |
| `constructor_results` | 12,105 | `constructorResultsId` | `points`, `status` (`'D'` for 2007 McLaren exclusion) (`1958–2024`) |

> **Excluded file:** `practice_sessions.csv` (2,051 raw rows) is archived in `raw_backup/` because 100% of its records belong to 2025–2026.

---

## 2. MySQL Analytical Views (`sql/step3_views.sql`)

| View Name | Rows | Grain | Derived Metrics |
| --- | ---: | --- | --- |
| `vw_race_results_enriched` | 25,394 | 1 row per race entry (`resultId`) | `decade`, `f1_era`, `status_category`, `is_win`, `is_podium`, `is_pole`, `is_points_finish`, `grid_gain`, `is_shared_drive` |
| `vw_season_driver_summary` | 3,085 | 1 row per `(season_year, driverId)` | `win_rate_pct`, `podium_rate_pct`, `computed_season_rank` (`DENSE_RANK`), `prev_season_points` & `yoy_points_delta` (`LAG`) |
| `vw_season_constructor_summary` | 1,089 | 1 row per `(season_year, constructorId)` | `finish_rate_pct`, `mechanical_dnf_rate_pct`, `season_points`, `champ_position` |
| `vw_pit_stop_strategy` | 11,371 | 1 row per `(raceId, driverId, stop_number)` | `duration_sec`, `is_red_flag_stop`, `is_race_winner`, `race_avg_clean_pit_sec` |
| `vw_qualifying_and_pace_summary` | 10,494 | 1 row per `(raceId, driverId)` qualifier | `laps_timed`, `best_lap_sec`, `avg_lap_sec`, `lap_time_stddev_sec`, `sprint_finish_position`, `sprint_points` |

---

## 3. Excel Workbook Structure (`excel/F1_Analytics_Dashboard.xlsx`)

| Worksheet Tab | Purpose | Source / Excel Table |
| --- | --- | --- |
| `Executive_Dashboard` | Interactive F1 pit-wall dashboard with KPI cards, 5 Slicers, and 5 PivotCharts | Linked to `KPI Cards` & PivotTables |
| `KPI Cards` | Staging formulas for the 5 headline KPIs (`75`, `1,125`, `25,394`, `59.7%`, `24.63 s`) | `vw_season_driver_summary`, `vw_race_results_enriched`, `vw_pit_stop_strategy` |
| `Pivot_Drivers` | `PivotTable1` (Top 10 Drivers) & `PivotTable2` (Season Champions `computed_season_rank = 1`) | `vw_race_results_enriched`, `vw_season_driver_summary` |
| `Pivot_Constructors` | `PivotTable3` (Top 10 Constructors) & `PivotTable4` (Decade Reliability %) | `vw_race_results_enriched` |
| `Pivot_Circuits_Strategy` | `PivotTable5` (Circuits & Grid Gain) & `PivotTable6` (Pit Stop Trend, `is_red_flag_stop = 0`) | `vw_race_results_enriched`, `vw_pit_stop_strategy` |
| `tbl_RaceResults` | Enriched race results table (`A1:AK25395`) | Excel Table `vw_race_results_enriched` |
| `tbl_DriverSeasons` | Season driver summary table (`A1:S3086`) | Excel Table `vw_season_driver_summary` |
| `tbl_ConstructorSeasons` | Season constructor summary table (`A1:P1090`) | Excel Table `vw_season_constructor_summary` |
| `tbl_PitStops` | Pit-stop strategy table (`A1:S11372`) | Excel Table `vw_pit_stop_strategy` |
| `tbl_QualiPace` | Qualifying & lap pace summary table (`A1:X10495`) | Excel Table `vw_qualifying_and_pace_summary` |
