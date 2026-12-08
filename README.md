# Formula 1 Performance & Strategy Analytics (1950–2024)

> Formula 1 generates an extraordinary amount of historical data—over 75 seasons, 1,125 Grands Prix, and nearly 700,000 rows covering everything from 1950s races where teammates shared the same car to millisecond pit-lane stops in 2024. Trying to analyze 15 separate raw CSV files directly inside Excel quickly runs into real headaches: 589,000+ lap-time rows slow spreadsheets down, pre-1900 driver birthdates break Excel date formatting, and historical quirks like mixed pit-stop formats or incomplete future-season records quietly distort averages.

To solve that properly, I built this end-to-end project using MySQL 8.0 for data engineering and Microsoft Excel for business intelligence. First, I created a clean 14-table relational warehouse in MySQL, filtering the dataset to 1950–2024 (698,614 rows), repairing malformed race intervals, flagging 1950–1964 shared-car drives so career totals never double-count, separating 481 red-flag stoppages from 10,890 normal pit-lane transits, and enforcing 24 foreign key constraints. Next, I built five denormalized SQL views and eight analytical queries using CTEs and window functions like DENSE_RANK and LAG to turn raw IDs and half a million lap records into clean, Pivot-ready metrics.

Finally, I connected Excel directly to those MySQL views through Power Query and designed a custom dark-mode Pit-Wall dashboard. Using six PivotTables, five PivotCharts, cross-connected Slicers, and dynamic KPI cards, the workbook lets anyone slice 75 years of racing by era, decade, season, team, or country. The numbers tell a compelling story: classified finish rates jumped from 50.28% in the 1950s (and a 43.84% reliability trough in the 1980s) to 85.51% in the 2020s, while constructor parity shifted from Ferrari holding a 22.99% classic win share to Mercedes (69.38%) and Red Bull (69.12%) dominating modern eras. Even pit-lane execution changed hands—after Red Bull led seven seasons, McLaren topped 2024 at 23.921 seconds, while the 2021 title fight swung across five lead changes into an unforgettable Abu Dhabi finale. Whether you are a recruiter reviewing SQL modeling or an F1 fan exploring race strategy, this project brings the entire data analysis workflow together clearly and reproducibly.

![MySQL 8.0](https://img.shields.io/badge/MySQL-8.0-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Microsoft Excel BI](https://img.shields.io/badge/Microsoft%20Excel-BI%20Dashboard-217346?style=for-the-badge&logo=microsoftexcel&logoColor=white)
![Power Query](https://img.shields.io/badge/Power%20Query-ODBC%20%2F%20Connector.NET-107C41?style=for-the-badge)
![Seasons Covered](https://img.shields.io/badge/Seasons-75%20(1950%E2%80%932024)-E10600?style=for-the-badge)
![Verified Rows](https://img.shields.io/badge/Verified%20Rows-698%2C614-1F2937?style=for-the-badge)
[![License: MIT](https://img.shields.io/badge/License-MIT-F59E0B?style=for-the-badge)](LICENSE)

[Executive KPIs](#executive-kpi-snapshot-19502024) · [Architecture](#system-architecture--relational-schema) · [SQL Cleaning Pipeline](#data-engineering--sql-cleaning-pipeline-sqlstep2_load_and_cleansql) · [Semantic Views & Queries](#analytical-sql-semantic-layer-sqlstep3_viewssql--sqlstep3_portfolio_queriessql) · [Key Insights](#key-analytical-insights-19502024) · [Excel BI Gallery](#excel-bi-dashboard--pivot-analysis-gallery) · [Quickstart](#repository-structure--quickstart-reproduction)

![Formula 1 Performance & Strategy Dashboard](screenshots/01_executive_dashboard.png)

---

## Executive Summary & Business Problem

Evaluating 75 years of Formula 1 performance on raw historical exports introduces severe analytical distortions: shifting championship scoring rules, `1950–1964` car-sharing rows that double-count race entries on joins, mixed pit-stop duration formats (`SS.mmm` vs. `M:SS.mmm`) contaminated by red-flag stoppages, malformed race intervals, and incomplete `2025–2026` pre-season records mixed into historical dimensions.

This portfolio project solves that end-to-end with strict separation of concerns:

1. **Deterministic SQL ETL (`MySQL 8.0`):** Prunes `2025–2026` records (`year <= 2024`), fixes data anomalies, isolates shared-car drives (`is_shared_drive`), normalizes pit-lane transit durations (`duration_sec` / `is_red_flag_stop`), and enforces **24 Foreign Key constraints** across **14 `InnoDB` tables** (**698,614 rows**).
2. **Analytical Semantic Layer (`sql/step3_views.sql` & `sql/step3_portfolio_queries.sql`):** Pre-aggregates **589,097** raw lap-time rows, engineers **6 technical F1 eras** and **5 reliability categories**, and answers **8 deep-dive business questions** using chained CTEs and window functions (`DENSE_RANK`, `RANK`, `LAG`, `SUM() OVER`, `AVG() OVER`).
3. **Interactive Pit-Wall BI (`excel/F1_Analytics_Dashboard.xlsx`):** Connects directly to the MySQL semantic layer via **Power Query** (`F1_project` ODBC / Connector/NET) to drive **5 typed Excel Data Tables**, **6 PivotTables**, **5 PivotCharts**, and **5 cross-filtered Slicers** inside a custom dark pit-wall executive dashboard.

---

## Executive KPI Snapshot (1950–2024)

| Metric | Verified Value | Analytical Scope & Source |
| --- | ---: | --- |
| **Seasons Covered** | **75** (`1950–2024`) | `seasons` / `vw_season_driver_summary` (`3,085` rows) |
| **Total Grands Prix** | **1,125** | `races` (`raceId <= 1125`) / `vw_race_results_enriched` |
| **Total Race Entries** | **25,394** | `results` *(incl. `172` shared-drive rows across `83` pairs)* |
| **Dimensions (Drivers / Constructors / Circuits)** | **814** / **203** / **77** | Cleaned MySQL dimension tables (`1950–2024`) |
| **Classified Finish Rate** | **59.70%** *(Dashboard badge: `59.7%`)* | `15,161 / 25,394` Finished + Lapped (`vw_race_results_enriched`) |
| **Clean Pit Stops (`2011–2024`)** | **10,890** | `vw_pit_stop_strategy` *(`481` red-flag stops `> 120s` excluded; `11,371` total)* |
| **Avg Clean Pit-Lane Transit Time** | **24.63 s** *(`24.627 s` exact mean)* | `vw_pit_stop_strategy` (`is_red_flag_stop = 0`) |
| **Qualifying & Pace Records (`1994–2024`)** | **10,494** | `vw_qualifying_and_pace_summary` *(aggregating `589,097` timed laps)* |

> [!NOTE]
> **75-Year Headline Arc:** Formula 1 evolved from a **50.28% classified finish rate** in the 1950s (and a **43.84%** reliability trough in the 1980s) to **85.51%** in the 2020s—driven by a **75.82% relative reduction in mechanical DNFs**. Meanwhile, constructor parity shifted toward multi-year technical dynasties (`Mercedes` at **69.38%** of Turbo-Hybrid wins; `Red Bull` at **69.12%** of Ground-Effect wins), pit crews converged around sub-24s pit-lane transit leaders (`McLaren` leading 2024 at **23.921 s**), and the **2021** championship produced **5 official lead changes** and a dead-even **369.5–369.5** tie entering the Abu Dhabi finale.

---

## System Architecture & Relational Schema

![Formula 1 Analytics Architecture & MySQL Schema](assets/f1_architecture_diagram.png)

### End-to-End Pipeline Flow

```mermaid
flowchart LR
    A["Raw CSVs (14 Active Files, 1950–2026)"] --> B["MySQL 8.0 Cleaning (f1_analytics, 24 FKs)"]
    B --> C["5 Analytical Views (vw_* + Q1–Q8)"]
    C --> D["Excel BI Dashboard (Power Query, 6 Pivots, 5 Slicers)"]
```

### Relational Schema Summary (`f1_analytics` — 14 Tables, 698,614 Rows)

- **6 Dimension & Schedule Tables:** `seasons` (`75`), `circuits` (`77`), `constructors` (`203`), `drivers` (`814`), `status` (`136`), and `races` (`1,125`).
- **8 Fact, Telemetry & Standings Tables:** `results` (`25,394`), `sprint_results` (`360`), `qualifying` (`10,494`), `lap_times` (`589,097`), `pit_stops` (`11,371`), `driver_standings` (`34,122`), `constructor_standings` (`13,241`), and `constructor_results` (`12,105`).
- Full column-level types, keys, and cleaning notes are documented in **[docs/data_dictionary.md](docs/data_dictionary.md)**.

---

## Data Engineering & SQL Cleaning Pipeline (`sql/step2_load_and_clean.sql`)

All database creation, ingestion, anomaly repair, and integrity validation happen reproducibly inside [`sql/step2_load_and_clean.sql`](sql/step2_load_and_clean.sql):

| Pipeline Stage | Verified Transformation / Rule Applied | Business & Analytical Impact |
| --- | --- | --- |
| **Schema & Bulk Ingestion** | Creates `f1_analytics` (`utf8mb4` / `utf8mb4_unicode_ci`, 14 `InnoDB` tables) and bulk-loads 14 CSVs via `LOAD DATA LOCAL INFILE` (`LF` endings, `NULLIF(@col, '')`). | Converts empty CSV strings cleanly to SQL `NULL` with strict numeric/date types (`DECIMAL(9,6)` coordinates, `DATE`, `TIME`, unsigned integer keys). |
| **2025–2026 Scope Pruning** | Deletes all `year >= 2025` / `raceId > 1125` records across fact and standings tables, plus unused `driverId > 861`, `constructorId > 211`, and `circuitId > 77`. | Locks the analytical scope to complete championship seasons (`1950–2024`), removing incomplete `2025–2026` fixtures and unreferenced dimensions. |
| **`practice_sessions.csv` Exclusion** | Excludes `practice_sessions.csv` (`2,051` raw rows; 100% `2025–2026` data) from the active schema; all 15 original CSVs remain preserved in `raw_backup/`. | Prevents empty or out-of-scope practice telemetry from entering the relational warehouse while maintaining a clean raw archive. |
| **Malformed Interval Repair** | Fixes `"+-8:13.256"` → `"-8:13.256"` in `results.time` (`WHERE time LIKE '+-%'`, Lando Norris, `2024 Austrian GP`). | Eliminates double-sign string corruption while preserving underlying `milliseconds`. |
| **Shared-Drive Flagging** | Adds `results.is_shared_drive TINYINT(1)` and flags `1950–1964` car-sharing entries (`GROUP BY raceId, driverId HAVING COUNT(*) > 1`; `172` rows across `83` pairs). | Allows `LEFT JOIN`s in `vw_pit_stop_strategy` and `vw_qualifying_and_pace_summary` (`is_shared_drive = 0`) without duplicating rows or inflating career totals. |
| **Pit-Stop Normalization & Red-Flag Filter** | Adds `duration_sec` (`ROUND(milliseconds / 1000.0, 3)` as `DECIMAL(10,3) NOT NULL`) and `is_red_flag_stop` (`1` when `milliseconds > 120000`). | Standardizes mixed text formats (`25.021` vs. `16:44.718`) and isolates `481` red-flag stoppages from the `10,890` normal pit-lane transits. |
| **Driver Standardization & Constraints** | Lowercases `drivers.driverRef`, upgrades `drivers.url` from `http://` to `https://`, and enforces `NOT NULL` on `dob`, `nationality`, and `url`. | Ensures uniform reference keys (`max_verstappen`, `hamilton`) and complete driver metadata after pruning `2025–2026` placeholders. |
| **Referential Integrity & Verification** | Enforces **24 Foreign Key constraints** across all child tables and executes a trailing `UNION ALL` row-count audit totaling **698,614 rows**. | Guarantees zero orphaned keys across all 14 tables prior to building downstream views or Excel Power Query connections. |

---

## Analytical SQL Semantic Layer (`sql/step3_views.sql` & `sql/step3_portfolio_queries.sql`)

### 5 Pivot-Ready MySQL Views ([`sql/step3_views.sql`](sql/step3_views.sql))

| View Name | Rows | Grain | Engineered Metrics & Logic |
| --- | ---: | --- | --- |
| `vw_race_results_enriched` | 25,394 | 1 row per race entry (`resultId`) | `decade`, 6 `f1_era` regulation tiers, 5 grouped `status_category` buckets, `is_win`, `is_podium`, `is_pole`, `is_points_finish`, `grid_gain`, `is_shared_drive` |
| `vw_season_driver_summary` | 3,085 | 1 row per `(season_year, driverId)` | Final-round standings merge, `win_rate_pct`, `podium_rate_pct`, `computed_season_rank` (`DENSE_RANK`), `prev_season_points` & `yoy_points_delta` (`LAG`) |
| `vw_season_constructor_summary` | 1,089 | 1 row per `(season_year, constructorId)` | `car_entries`, `finish_rate_pct`, `mechanical_dnf_rate_pct`, `season_points`, `champ_position` |
| `vw_pit_stop_strategy` | 11,371 | 1 row per `(raceId, driverId, stop_number)` (`2011–2024`) | Normalized `duration_sec`, `is_red_flag_stop`, `is_race_winner`, `race_avg_clean_pit_sec` (`AVG(...) OVER (PARTITION BY raceId)`) |
| `vw_qualifying_and_pace_summary` | 10,494 | 1 row per `(raceId, driverId)` qualifier (`1994–2024`) | Pre-aggregates `589,097` timed laps into `laps_timed`, `best_lap_sec`, `avg_lap_sec`, `lap_time_stddev_sec` (`STDDEV_SAMP`), plus `sprint_finish_position` & `sprint_points` |

### 8 Portfolio Analytical Queries ([`sql/step3_portfolio_queries.sql`](sql/step3_portfolio_queries.sql))

| Query | Analytical Question | Source View / Table | Core SQL Techniques |
| :---: | --- | --- | --- |
| **Q1** | Top 15 all-time drivers by wins & efficiency (`min. 50 entries`) | `vw_race_results_enriched` | Conditional `SUM()` flags, `HAVING COUNT(*) >= 50`, multi-key `ORDER BY`, `LIMIT 15` |
| **Q2** | Top 3 constructors per F1 era & win concentration | `vw_race_results_enriched` | Chained CTEs (`WITH`), window sum share (`SUM() OVER`), `DENSE_RANK() OVER (PARTITION BY f1_era)` |
| **Q3** | 75-year reliability evolution across decades | `vw_race_results_enriched` | Multi-bucket `CASE` conditional aggregation, percentage share normalization |
| **Q4** | Top "Sunday Chargers" (highest avg `grid_gain`, `min. 50 starts`) | `vw_race_results_enriched` | Filter guards (`grid > 0 AND finish_position IS NOT NULL`), `AVG(grid_gain)`, `HAVING` |
| **Q5** | Teammate qualifying & Grand Prix points battles (`2014–2024`) | `vw_qualifying_and_pace_summary` | CTE aggregation + `RANK() OVER (PARTITION BY season_year, constructor_name)` |
| **Q6** | Fastest pit-stop crews by season (`2011–2024`, clean stops only) | `vw_pit_stop_strategy` | Outlier exclusion (`is_red_flag_stop = 0`), `HAVING COUNT(*) >= 20`, `DENSE_RANK()` |
| **Q7** | Circuit difficulty, DNF leaders & pole-to-win profile (`min. 15 races`) | `vw_race_results_enriched` | `COUNT(DISTINCT raceId)`, safe division with `NULLIF()`, `pole_to_win_pct` |
| **Q8** | Round-by-round 2021 championship battle (`Verstappen` vs. `Hamilton`) | `driver_standings`, `races`, `drivers` | Dimension-to-standings joins tracking cumulative points, wins, and round position |

---

## Key Analytical Insights (1950–2024)

### 1. Driver Dominance vs. Era Efficiency (Q1 & Q4)
- **All-Time Volume Benchmark:** **Lewis Hamilton** leads Formula 1 history in **wins (`105`)**, **podiums (`202`)**, and **poles (`104`)** across **356** entries (`29.49%` win rate, `56.74%` podium rate), ahead of **Michael Schumacher** (`91` wins, `29.55%`)—both tied at **7** World Championships.
- **Peak Modern & Classic Efficiency:** **Max Verstappen** holds the highest win rate among modern drivers (`50+` entries) at **30.14%** (`63` wins in `209` entries, `4` straight titles `2021–2024`), while **Juan Fangio** (**41.38%**, `24` wins in `58` entries) and **Jim Clark** (**34.25%**, `25` wins in `73` entries) set the historic ceiling. **Fernando Alonso** leads longevity in the Top 15 with **404** entries (`32` wins, `106` podiums).
- **The "Sunday Charger" Structural Ceiling (Q4):** **Marc Surer** (`1980–1986`) leads all qualified drivers with **+8.29** net positions gained per classified finish (`avg_grid 17.25` → `avg_finish 8.96` across `51` starts), followed by **Jochen Mass** (**+6.83**) and **Pierluigi Martini** (**+6.40**). Every Top-15 charger raced predominantly during **1973–2002**, when `31%–50%` attrition rewarded durable midfielders while elite qualifiers (`P1–P4`) hit an upward grid ceiling.

### 2. Constructor Dynasties Across 6 Technical Eras (Q2)
- **Ferrari's Longevity:** With **249** all-time wins and **841** podiums, **Ferrari** is the **only constructor to rank Top 3 in all 6 F1 eras**, ahead of **McLaren** (`185` wins), **Mercedes** (`129`), **Red Bull** (`122`), and **Williams** (`114`).
- **Winner-Take-Most Concentration:** Parity tightened dramatically under modern multi-year regulations—**Mercedes** won **69.38%** (`111 / 160`) of `2014–2021 Turbo-Hybrid` races (Top 3 won **97.50%**), matched by **Red Bull** at **69.12%** (`47 / 68`) in `2022–2024 Ground-Effect`, compared with Ferrari leading the `1950–1969 Classic` era at just **22.99%** (`43 / 187` driver-win rows).

| F1 Era | #1 Constructor | #1 Wins (Era Share) | #2 Constructor | #3 Constructor | Top 3 Combined Share |
| --- | --- | ---: | --- | --- | ---: |
| **1950-1969 Classic** | **Ferrari** | 43 (`22.99%`) | Lotus-Climax (`22`) | BRM (`13`) | **41.71%** (`78 / 187`) |
| **1970-1989 Turbo/Aero** | **McLaren** | 76 (`25.33%`) | Ferrari (`55`) | Team Lotus (`43`) | **58.00%** (`174 / 300`) |
| **1990-2008 V10/V8** | **Ferrari** | 112 (`35.11%`) | McLaren (`82`) | Williams (`71`) | **83.07%** (`265 / 319`) |
| **2009-2013 KERS** | **Red Bull** | 47 (`50.00%`) | McLaren (`20`) | Ferrari (`12`) | **84.04%** (`79 / 94`) |
| **2014-2021 Turbo-Hybrid** | **Mercedes** | 111 (**69.38%**) | Red Bull (`28`) | Ferrari (`17`) | **97.50%** (`156 / 160`) |
| **2022-2024 Ground-Effect** | **Red Bull** | 47 (**69.12%**) | Ferrari (`10`) | McLaren (`6`) | **92.65%** (`63 / 68`) |

### 3. 75-Year Reliability Transformation (Q3)
Classified finish rates jumped **+35.23 percentage points** from the 1950s (**50.28%**) to the 2020s (**85.51%**)—and **+41.67 pp** from the 1980s turbocharging fragility trough (**43.84%**, `39.77%` mechanical DNFs). Accident/incident DNFs peaked at **17.36%** in the 1990s before dropping to **4.25%** in the 2020s.

| Decade | Races | Entries | Classified % *(Finished + Lapped)* | Mechanical / Technical DNF % | Accident / Incident DNF % |
| --- | ---: | ---: | ---: | ---: | ---: |
| **1950s** | 84 | 1,957 | 50.28% | 39.04% | 8.48% |
| **1960s** | 100 | 2,038 | 47.01% | 38.03% | 6.33% |
| **1970s** | 144 | 3,476 | 51.24% | 32.34% | 12.37% |
| **1980s** | 156 | 3,958 | **43.84%** | **39.77%** | 12.83% |
| **1990s** | 162 | 3,894 | 50.15% | 30.84% | **17.36%** |
| **2000s** | 174 | 3,639 | 67.88% | 19.46% | 11.38% |
| **2010s** | 198 | 4,293 | 80.39% | 11.90% | 7.24% |
| **2020s** | 107 | 2,139 | **85.51%** | **9.44%** | **4.25%** |

### 4. Teammate Duels, Pit-Stop Execution & Circuit Profiles (Q5–Q8)
- **Teammate Separation (Q5):** **Max Verstappen** outscored **Sergio Pérez** across all 4 seasons (`2021–2024`) as his Saturday qualifying gap doubled from `3.59` places in 2021 to `6.33` places in 2024 (`399.0` vs. `138.0` GP points; `2.92` vs. `9.25` avg quali). At Mercedes, **George Russell** outscored **Lewis Hamilton** on GP points in **2 of 3 seasons** (`262.0` vs. `233.0` in `2022`; `226.0` vs. `207.0` in `2024`, while Hamilton led `217.0` vs. `157.0` in `2023`).
- **Pit-Lane Transit Leaders (Q6):** Across **10,890** clean stops (`2011–2024`, mean **24.627 s**), **Red Bull** topped **7 of 14 seasons** (`2011–2013`, `2019–2022`), followed by **Mercedes** (`4`), **Ferrari** (`2`), and **McLaren** (`1`)—with **McLaren** capturing its first #1 crown in **2024** at **23.921 s** (`77` stops) ahead of Alpine (`24.221 s`) and Mercedes (`24.250 s`).
- **Circuit Attrition vs. Pole Dominance (Q7):** Across the **27 circuits** with 15+ races, **Watkins Glen** (`51.92%` DNF) and **Kyalami** (`50.92%` DNF) reflect historic 1960s–1990s attrition, while modern **Yas Marina** records just **14.88%** DNF. **Barcelona-Catalunya** exhibits the highest pole-to-win conversion (**70.59%**), contrasting sharply with slipstream-heavy **Monza** (**32.89%** across `74` races).
- **2021 Title Climax (Q8):** Across **22 rounds**, **Max Verstappen** and **Lewis Hamilton** traded **5 official championship lead changes**—Hamilton peaked at `+14` (R4), Verstappen broke away to `+32` (R9), Hamilton won three straight races (`São Paulo`, `Qatar`, `Saudi Arabia`) to tie **369.5–369.5** leaving R21 (Verstappen leading on `9` vs. `8` wins), and Verstappen sealed the championship in Abu Dhabi **395.5 to 387.5** (`10` wins to `8`).

👉 **[Read the Full 8-Query Findings & Complete Data Tables](docs/key_insights.md)**

---

## Excel BI Dashboard & Pivot Analysis Gallery

[`excel/F1_Analytics_Dashboard.xlsx`](excel/F1_Analytics_Dashboard.xlsx) is a **10-worksheet Microsoft Excel BI workbook** backed by **Power Query** (`F1_project` 64-bit MySQL ODBC DSN or MySQL Connector/NET `MySQL.Database`), **5 typed Excel Data Tables**, **6 PivotTables**, **5 PivotCharts**, and **5 cross-connected Slicers** (`f1_era`, `decade`, `season_year`, `constructor_name`, `circuit_country`) layered over custom dark Pit-Wall UI graphics in [`assets/`](assets/) (`f1_pitwall_telemetry_bg.png`, `f1_title_banner.png`, `f1_kpi_card.png`, `f1_slicer_panel.png`, `f1_dashboard_background.png`).

| Workbook Layer | Worksheets | Components & Scope |
| --- | --- | --- |
| **Presentation & KPIs** | `Executive_Dashboard`, `KPI Cards` | Pit-wall hero dashboard with 5 KPI badges, 5 cross-filtering Slicers, and 5 PivotCharts backed by dynamic formulas (`UNIQUE`, `COUNTIFS`, `AVERAGEIF`) |
| **Pivot Analysis** | `Pivot_Drivers`, `Pivot_Constructors`, `Pivot_Circuits_Strategy` | **6 PivotTables (`PivotTable1`–`PivotTable6`)** + **5 PivotCharts** + sheet-level slicers (incl. `driver_name` for pit-stop filtering on `PivotTable6`) |
| **Power Query Tables** | `tbl_RaceResults` (`A1:AK25395`), `tbl_DriverSeasons` (`A1:S3086`), `tbl_ConstructorSeasons` (`A1:P1090`), `tbl_PitStops` (`A1:S11372`), `tbl_QualiPace` (`A1:X10495`) | Typed Excel Tables fed directly from the 5 `vw_*` MySQL analytical views |

### Constructors & 75-Year Reliability (`Pivot_Constructors`)

Tracks career wins, podiums, and championship points across the Top 10 constructors (`PivotTable3`, Grand Total `952` wins / `2,717` podiums / `42,133.91` pts) alongside the decade-by-decade `100%` stacked reliability evolution (`PivotTable4` — `Finished` + `Lapped` climbing from `50.28%` in the 1950s to `85.51%` in the 2020s).

![Pivot Constructors & Reliability Evolution](screenshots/03_pivot_constructors.png)

### Circuits & Pit-Stop Strategy (`Pivot_Circuits_Strategy`)

Pairs the Top 12 most-visited Grand Prix circuits (`PivotTable5`, `12,703` combined race entries and `+3.02` average grid gain led by Monza and Nürburgring) with the `2011–2024` clean pit-stop trend (`PivotTable6`, filtered to `is_red_flag_stop = 0`, averaging `24.63 s` across `10,890` clean stops) and interactive `season_year` / `driver_name` slicers.

![Pivot Circuits & Pit-Stop Strategy](screenshots/04_pivot_circuits_strategy.png)

### Drivers & 75-Season Champions (`Pivot_Drivers`)

<details>
<summary>Expand <strong>Pivot_Drivers</strong> Worksheet Screenshot — Top 10 Drivers (<code>PivotTable1</code>) &amp; Complete 1950–2024 Season Champions (<code>PivotTable2</code>)</summary>

![Pivot Drivers & 75-Season Champions](screenshots/02_pivot_drivers.png)

</details>

---

## Repository Structure & Quickstart Reproduction

### Repository Structure

```text
F1/
├── *.csv                                       # 14 active source CSVs (filtered to 1950–2024 in MySQL)
├── raw_backup/                                 # Untouched local archive of all 15 original CSVs (gitignored)
├── sql/
│   ├── step2_load_and_clean.sql                # Schema DDL, CSV bulk load, 2025–2026 pruning, cleaning & 24 FKs
│   ├── step3_views.sql                         # 5 Pivot-ready analytical views (vw_*)
│   └── step3_portfolio_queries.sql             # 8 CTE & window-function portfolio queries (Q1–Q8)
├── excel/
│   └── F1_Analytics_Dashboard.xlsx             # 10-sheet Excel BI workbook (Power Query, 6 Pivots, 5 Slicers)
├── assets/
│   ├── f1_architecture_diagram.png             # End-to-end architecture & relational schema diagram
│   ├── f1_pitwall_telemetry_bg.png             # 4K (3840x2160) F1 pit-wall telemetry backdrop
│   ├── f1_title_banner.png                     # Dashboard header graphic
│   ├── f1_kpi_card.png                         # KPI badge frame
│   ├── f1_slicer_panel.png                     # Slicer sidebar frame
│   └── f1_dashboard_background.png             # Alternate grid-framed dashboard backdrop
├── screenshots/
│   ├── 01_executive_dashboard.png              # Executive Dashboard preview
│   ├── 02_pivot_drivers.png                    # Pivot_Drivers worksheet preview
│   ├── 03_pivot_constructors.png               # Pivot_Constructors worksheet preview
│   └── 04_pivot_circuits_strategy.png          # Pivot_Circuits_Strategy worksheet preview
├── docs/
│   ├── data_dictionary.md                      # Full MySQL table, view & Excel worksheet reference
│   ├── key_insights.md                         # Complete 8-query findings, benchmarks & data tables
│   ├── setup_guide.md                          # Step-by-step MySQL + Power Query setup & troubleshooting
│   └── superpowers/                            # Project design spec & implementation plan
├── LICENSE                                     # MIT License
└── README.md
```

### Quickstart Reproduction

1. **Enable `LOCAL INFILE` & Update CSV Paths:**
   - In **MySQL Workbench 8.0** (`Connection → Advanced → Others`), add `OPT_LOCAL_INFILE=1` (or connect via CLI with `mysql -u root -p --local-infile=1`).
   - Open [`sql/step2_load_and_clean.sql`](sql/step2_load_and_clean.sql) and update the 14 `LOAD DATA LOCAL INFILE` paths on **lines 221–307** from `C:/Users/shash/Desktop/F1/` to your local clone directory using forward slashes (`/`), preserving Unix `LF` line endings on the `.csv` files.
2. **Build Database, Analytical Views & Portfolio Queries:**
   ```powershell
   mysql -u root -p --local-infile=1 < sql/step2_load_and_clean.sql
   mysql -u root -p f1_analytics < sql/step3_views.sql
   mysql -u root -p f1_analytics < sql/step3_portfolio_queries.sql
   ```
   Confirm `698,614` total rows across the 14 tables and exact view counts (`25,394`, `3,085`, `1,089`, `11,371`, `10,494`).
3. **Refresh the Excel BI Dashboard:**
   - Configure a 64-bit **MySQL Connector/ODBC** DSN named `F1_project` pointing to `localhost:3306` / `f1_analytics` (or update the 5 Power Query sources to `MySQL.Database("localhost:3306", "f1_analytics")` using **MySQL Connector/NET**).
   - Open [`excel/F1_Analytics_Dashboard.xlsx`](excel/F1_Analytics_Dashboard.xlsx), click **Enable Content**, and run **Data → Refresh All**.

For detailed ODBC/Connector.NET instructions, formula definitions, and error fixes, see **[docs/setup_guide.md](docs/setup_guide.md)** and **[docs/data_dictionary.md](docs/data_dictionary.md)**.

---

## License & Data Attribution

- **License:** Released under the **MIT License** — see [`LICENSE`](LICENSE) (`Copyright (c) 2026 nyalakondasheshankadesai-jpg / Sheshanka Desai Nyalakonda`).
- **Dataset Attribution:** Historical FIA Formula 1 World Championship data structured in Ergast-compatible CSV format covering the **1950–2024** seasons (filtered cleanly from `1950–2026` raw source exports).
