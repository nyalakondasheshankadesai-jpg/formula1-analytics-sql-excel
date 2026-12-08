# Formula 1 (1950–2024) SQL + Excel Data Analysis Project — Design Specification

**Date:** 2026-12-01  
**Workspace:** `c:\Users\shash\Desktop\F1`  
**Target Stack:** Python 3.13 (ETL & automation), MySQL 8.0 (`f1_analytics`), Microsoft Excel (`F1_Analytics_Dashboard.xlsx` with native Tables, PivotTables, PivotCharts, and Slicers)

---

## 1. Project Overview & Goals

Build an end-to-end, portfolio-ready Formula 1 data analysis project spanning **75 seasons (1950–2024)** and **1,125 Grand Prix events**. The workflow follows strict data-engineering separation of concerns:

1. **Clean & Filter (`Python`):** Preserve all 15 original 1950–2026 source CSVs untouched in the workspace root (`c:\Users\shash\Desktop\F1\*.csv`), filter out all **2025–2026** records, fix known anomalies, and write validated 1950–2024 datasets to `data/cleaned/`.
2. **Model & Aggregate (`MySQL 8.0`):** Load the 14 active cleaned tables (698,614 rows total) into a strictly typed relational database (`f1_analytics`) with Primary Keys, Foreign Keys, and indexes; transform raw IDs and 589,097 lap-time rows into 5 human-readable, Pivot-ready SQL Views (`vw_*`) plus 8 portfolio SQL queries.
3. **Visualize & Analyze (`Excel`):** Populate formatted Excel Tables from the MySQL analytical views and build native Excel **PivotTables**, **PivotCharts**, **Slicers**, and an interactive **Executive Dashboard** in `excel/F1_Analytics_Dashboard.xlsx`, accompanied by a live-refresh **ODBC / Power Query Guide**.

---

## 2. Directory Structure

```text
c:\Users\shash\Desktop\F1\
├── *.csv                                       # Original 15 raw CSVs (1950–2026, preserved untouched)
├── data\
│   ├── cleaned\                                # 14 active cleaned CSVs (1950–2024) + cleaning_summary.json
│   └── sql_exports\                            # Tab-delimited/CSV view exports generated from MySQL views
├── sql\
│   ├── 01_schema.sql                           # DDL for f1_analytics (14 tables, PKs, FKs, indexes)
│   ├── 02_load_data.sql                        # Reference SQL load script (complemented by load_mysql.py)
│   ├── 03_analytics_views.sql                  # 5 denormalized, Pivot-ready analytical views
│   └── 04_portfolio_queries.sql                # 8 documented portfolio SQL queries (CTEs, windows)
├── scripts\
│   ├── clean_data.py                           # Step 1: Filter 2025–2026 & clean anomalies -> data/cleaned/
│   ├── load_mysql.py                           # Step 2 & 3: Create DB, load CSVs, build views, verify counts
│   └── build_excel_dashboard.py                # Step 4: Export SQL views -> Excel Tables, PivotTables, Charts, Dashboard
├── excel\
│   └── F1_Analytics_Dashboard.xlsx             # Final multi-tab Excel BI workbook
├── docs\
│   ├── superpowers\specs\
│   │   └── 2026-12-01-f1-sql-excel-design.md   # This design specification
│   ├── data_dictionary.md                      # Table, view, and column reference
│   └── odbc_power_query_guide.md               # Step-by-step live MySQL-to-Excel refresh instructions
└── README.md                                   # Portfolio showcase overview & run instructions
```

---

## 3. Phase 1 — Data Cleaning & 2025–2026 Filtering (`scripts/clean_data.py`)

### 3.1 Filtering Scope (`year <= 2024`)
All records associated with `year IN (2025, 2026)` are excluded (`raceId > 1125`):

| Table | Raw Rows (1950–2026) | Cleaned Rows (1950–2024) | Removed Rows | Notes |
| --- | ---: | ---: | ---: | --- |
| `seasons.csv` | 77 | 75 | 2 | Removes `2025`, `2026` |
| `races.csv` | 1,169 | 1,125 | 44 | Removes 24 (2025) + 20 (2026), eliminating `2026 R16` anomaly |
| `results.csv` | 26,313 | 25,394 | 919 | Restores clean `fastestLapSpeed` coverage (2004–2024) |
| `sprint_results.csv` | 612 | 360 | 252 | Keeps 18 sprint races (2021–2024) |
| `qualifying.csv` | 11,410 | 10,494 | 916 | Covers 1994–2024 |
| `practice_sessions.csv` | 2,051 | 0 | 2,051 | **100% 2025–2026 data; excluded from active MySQL schema** |
| `lap_times.csv` | 639,293 | 589,097 | 50,196 | Covers 1996–2024 |
| `pit_stops.csv` | 13,029 | 11,371 | 1,658 | Covers 2011–2024 |
| `driver_standings.csv` | 35,072 | 34,122 | 950 | Covers 1950–2024 |
| `constructor_standings.csv` | 13,701 | 13,241 | 460 | Covers 1958–2024 |
| `constructor_results.csv` | 12,565 | 12,105 | 460 | Covers 1958–2024 |
| `drivers.csv` | 835 | 814 | 21 | Prunes 21 2025–2026-only drivers (incl. all 16 missing `dob`/`nationality`/`url`) |
| `constructors.csv` | 205 | 203 | 2 | Prunes `Audi` (`215`) and `Cadillac F1 Team` (`216`) |
| `circuits.csv` | 78 | 77 | 1 | Prunes `Madring` (`79`) |
| `status.csv` | 136 | 136 | 0 | All 136 statuses remain actively referenced |

### 3.2 Cleaning & Standardization Rules
1. **Whitespace & Missing Values:** Trim leading/trailing whitespace on all string columns; represent missing values consistently as empty cells (converted to SQL `NULL` upon MySQL load).
2. **`results.csv` Interval Fix:** Clean the malformed double-sign string `"+-8:13.256"` (Lando Norris, 2024 Austrian GP, `resultId=46187`, `raceId=1112`, `driverId=845`) to `"-8:13.256"`, preserving `milliseconds = 4596054`.
3. **`results.csv` & `sprint_results.csv` Shared Drives & Timing Flags:**
   - Add derived boolean column `is_shared_drive` (`1` where `(raceId, driverId)` appears more than once in `results.csv`—89 pairs across 1950–1964—else `0`) so analysts can accurately count distinct race entries vs. car-share entries.
   - Preserve all 36 `results` rows and 3 `sprint_results` rows that carry `milliseconds` with empty `time`.
4. **`pit_stops.csv` Duration Normalization:**
   - Standardize the mixed `duration` column (floats like `25.021` vs. `M:SS.mmm` like `16:44.718`) by adding `duration_sec` (`ROUND(milliseconds / 1000.0, 3)`) and `is_red_flag_stop` (`1` when `milliseconds > 120000`, else `0`).
5. **`drivers.csv` Standardization:**
   - Lowercase `driverRef` (`scott_Brown` → `scott_brown`, `Cannoc` → `cannoc`).
   - Normalize `url` scheme from `http://` to `https://` across all 814 retained drivers.
   - Add `full_name` (`CONCAT(forename, ' ', surname)` convenience column or compute in SQL view; keep `drivers.csv` schema backward-compatible and compute `full_name` in SQL views).
6. **Automated Post-Clean Checks:** Verify zero 2025–2026 IDs remain, zero orphan foreign keys exist across all 14 files, and every column validates against its target MySQL type.

---

## 4. Phase 2 — MySQL 8.0 Database & Analytical Layer (`sql/`, `scripts/load_mysql.py`)

### 4.1 Relational Schema (`sql/01_schema.sql`)
- Database: `CREATE DATABASE IF NOT EXISTS f1_analytics CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
- **14 Tables (`InnoDB`):**
  - Dimensions: `seasons`, `circuits`, `constructors`, `drivers`, `status`, `races`.
  - Facts: `results`, `sprint_results`, `qualifying`, `lap_times`, `pit_stops`, `driver_standings`, `constructor_standings`, `constructor_results`.
- Strict SQL typing: `INT`, `SMALLINT`, `TINYINT`, `DECIMAL(10,3)`, `DECIMAL(9,6)` (lat/lng), `DATE`, `TIME`, `VARCHAR`, `BOOLEAN`.
- Full Primary Key + Foreign Key constraints (`ON DELETE RESTRICT ON UPDATE CASCADE`) and analytical indexes:
  - `races(year, round)`, `races(circuitId)`
  - `results(raceId, driverId)`, `results(constructorId)`, `results(statusId)`
  - `lap_times(raceId, driverId, lap)` (Composite PK)
  - `pit_stops(raceId, driverId, stop)` (Composite PK)
  - `qualifying(raceId, driverId)`
  - `driver_standings(raceId, driverId)`, `constructor_standings(raceId, constructorId)`

### 4.2 Automated Loader (`scripts/load_mysql.py`)
- Reads MySQL connection parameters from environment variables (`F1_MYSQL_HOST`, `F1_MYSQL_PORT`, `F1_MYSQL_USER`, `F1_MYSQL_PASSWORD`) or prompts interactively via `getpass` when run in a terminal (zero hardcoded credentials; passes password via subprocess `MYSQL_PWD` environment variable rather than CLI flags).
- Uses the local `mysql.exe` (`MySQL Server 8.0`) client via `subprocess` (requiring zero external Python MySQL packages): executes `sql/01_schema.sql`, enables `local_infile` for the session to bulk-load all 14 cleaned CSVs with explicit `NULLIF(@col, '')` mapping, executes `sql/03_analytics_views.sql`, asserts exact row-count parity between `data/cleaned/*.csv` and MySQL tables, and exports the 5 verified `vw_*` views into `data/sql_exports/`.

### 4.3 Five Pivot-Ready Analytical Views (`sql/03_analytics_views.sql`)
1. **`vw_race_results_enriched` (25,394 rows):**
   - Joins `results`, `races`, `drivers`, `constructors`, `circuits`, and `status`.
   - Derived dimensions & metrics: `decade`, `f1_era` (`1950–1969 Classic`, `1970–1989 Turbo/Aero`, `1990–2008 V10/V8`, `2009–2013 KERS`, `2014–2021 Turbo-Hybrid`, `2022–2024 Ground-Effect`), `status_category` (`Finished`, `Lapped`, `Mechanical/Reliability`, `Accident/Collision`, `DSQ/Withdrawn/DNS`), `is_win`, `is_podium`, `is_pole`, `is_points_finish`, `grid_gain` (`CASE WHEN grid > 0 AND position IS NOT NULL THEN grid - position ELSE NULL END`), and `is_shared_drive`.
2. **`vw_season_driver_summary`:**
   - Season-by-driver rollup combining `vw_race_results_enriched` and final-round `driver_standings`.
   - Includes `starts`, `wins`, `podiums`, `poles`, `mechanical_dnfs`, `total_points`, `win_rate_pct`, `championship_rank` (`DENSE_RANK()`), `prev_season_points`, and `yoy_points_delta` (`LAG()`).
3. **`vw_season_constructor_summary`:**
   - Season-by-constructor rollup combining race metrics and final-round `constructor_standings` (`wins`, `podiums`, `finish_rate_pct`, `mechanical_dnf_rate_pct`, `total_points`, `championship_rank`).
4. **`vw_pit_stop_strategy` (11,371 rows, 2011–2024):**
   - Joins `pit_stops`, `races`, `drivers`, `circuits`, and `results` (to attach `constructor_name`, `final_position`, and `is_win`).
   - Exposes `duration_sec`, `is_red_flag_stop`, and `race_avg_pit_sec` (excluding red-flag stops) via window functions.
5. **`vw_qualifying_and_pace_summary` (10,494 rows, 1994–2024):**
   - Pre-aggregates the 589,097 `lap_times` rows per `(raceId, driverId)` (`total_laps_timed`, `best_lap_sec`, `avg_lap_sec`, `lap_time_stddev_sec`) and joins with `qualifying`, `results`, `races`, `drivers`, `constructors`, and `sprint_results` (`sprint_points`, `sprint_position`).

### 4.4 Portfolio SQL Queries (`sql/04_portfolio_queries.sql`)
8 documented, runnable queries demonstrating advanced SQL:
1. All-time Driver Dominance & Win-Efficiency Leaders (min. 50 starts)
2. Constructor Era Dominance & Points Share (`SUM() OVER (PARTITION BY f1_era)`)
3. Reliability Evolution Across 75 Years (Mechanical DNF % by Decade)
4. Qualifying vs. Race Conversion & Best "Sunday Chargers" (Average `grid_gain` by Driver/Circuit)
5. Teammate Head-to-Head Qualifying & Points Comparison (Self-join / Window CTEs, 2014–2024)
6. Fastest Pit-Stop Crews & Strategy Impact (2011–2024, filtering `is_red_flag_stop = 0`)
7. Circuit Difficulty Index (DNF Rate, Lap-Time Consistency, Overtaking Gain)
8. Championship Battle Trajectory (Cumulative Points Round-by-Round for Title Contenders)

---

## 5. Phase 3 — Excel Workbook, PivotTables, Charts & Dashboard (`excel/F1_Analytics_Dashboard.xlsx`)

### 5.1 Generation Strategy
`scripts/build_excel_dashboard.py` reads the verified view datasets exported by `load_mysql.py` in `data/sql_exports/`, writes clean typed data worksheets via `openpyxl`, and then drives local Microsoft Excel (`EXCEL.EXE` via `win32com.client`) to convert ranges into native Excel Tables (`tbl_*`) and construct `PivotCache`s, `PivotTable`s, `PivotChart`s, and `Slicer`s, recalculates, and saves `excel/F1_Analytics_Dashboard.xlsx`.

### 5.2 Nine-Sheet Workbook Blueprint
1. **`Executive_Dashboard`** — Single-screen executive BI view:
   - **KPI Summary Strip** (formula-linked to PivotTables): `75 Seasons`, `1,125 Races`, `814 Drivers`, `203 Constructors`, `Overall Finish Rate %`, `Avg Clean Pit Stop (s)`.
   - **Interactive Slicers** connected across PivotTables: `F1 Era`, `Decade`, `Year`, `Constructor Name`, `Circuit Country`.
   - **5 Linked Charts:**
     1. Top 10 Drivers by Wins & Podiums (Clustered Bar Chart)
     2. Constructor Dominance Across F1 Eras (Stacked Column Chart)
     3. Race Finish vs. Mechanical DNF vs. Accident Rate by Decade (100% Stacked Column Chart)
     4. Average Normal Pit-Stop Duration Trend 2011–2024 (Line Chart)
     5. Top 10 Circuits by Race Count & Average Grid Gain / DNF Rate (Combo/Bar Chart)
2. **`Pivot_Drivers`** — 3 native PivotTables:
   - Driver Wins, Podiums, Poles & Win % (filterable by Era / Constructor)
   - Season Championship Top Finishers (Season × Driver Points & Rank)
   - Qualifying Position vs. Average Race Finish & Grid Gain
3. **`Pivot_Constructors`** — 2 native PivotTables:
   - Constructor All-Time Wins, Podiums, Points & Finish Rate
   - Decade Reliability Matrix (`Decade × Status Category`)
4. **`Pivot_Circuits_Strategy`** — 2 native PivotTables:
   - Circuit Race Count, DNF %, and Mean Grid Gain by Country/Circuit
   - Constructor Pit-Stop Performance (2011–2024, `is_red_flag_stop = 0`)
5. **`Data_Race_Results`** — Excel Table `tbl_RaceResults` (`vw_race_results_enriched`, 25,394 rows)
6. **`Data_Season_Standings`** — Excel Tables `tbl_DriverSeasons` & `tbl_ConstructorSeasons` (`vw_season_driver_summary`, `vw_season_constructor_summary`)
7. **`Data_Pit_Stops`** — Excel Table `tbl_PitStops` (`vw_pit_stop_strategy`, 11,371 rows)
8. **`Data_Quali_Pace`** — Excel Table `tbl_QualiPace` (`vw_qualifying_and_pace_summary`, 10,494 rows)
9. **`ODBC_&_Project_Guide`** — Data dictionary, metric formulas, SQL query summaries, and step-by-step MySQL ODBC / Power Query live-connection instructions.

---

## 6. Verification & Acceptance Criteria

1. **Cleaning Verification (`clean_data.py`):** Exact row counts match Section 3.1; 0 rows with `year >= 2025`; 0 invalid types; 0 orphan foreign keys; `"+-8:13.256"` resolved.
2. **MySQL Verification (`load_mysql.py`):** All 14 tables loaded with exact CSV row-count parity; all 5 `vw_*` views return non-empty, NULL-safe results; all 8 queries in `04_portfolio_queries.sql` execute without error.
3. **Excel Verification (`build_excel_dashboard.py` + Excel inspection):** All 9 sheets present; all Excel Tables, PivotTables, Slicers, and PivotCharts render cleanly with 0 `#REF!`, `#NAME?`, `#VALUE!`, or `#DIV/0!` errors; visual inspection of exported dashboard sheets confirms readable formatting and non-overlapping charts.
