# Setup & Reproduction Guide — F1 Analytics (1950–2024)

This guide provides step-by-step instructions to reproduce the **MySQL 8.0** relational database (`f1_analytics`), analytical views, portfolio SQL queries, and **Microsoft Excel** Power Query dashboard (`excel/F1_Analytics_Dashboard.xlsx`).

---

## Prerequisites

1. **MySQL 8.0** (MySQL Server 8.0 + MySQL Workbench 8.0 or `mysql` CLI).
2. **Microsoft Excel** (Microsoft 365 or Excel 2021+ on Windows recommended for Power Query, PivotCharts, Slicers, and the `UNIQUE()` dynamic array formula used on `KPI Cards`).
3. **MySQL Connectivity Driver for Excel Power Query** (choose based on your refresh method):
   - **MySQL Connector/ODBC (8.0+ Unicode Driver, 64-bit for 64-bit Excel)** — matches the preconfigured `dsn=F1_project` ODBC connection embedded in `excel/F1_Analytics_Dashboard.xlsx`.
   - **MySQL Connector/NET** — required if you want to connect or refresh via Excel's native **Data → Get Data → From Database → From MySQL Database** (`MySQL.Database`) connector.
4. **Source CSVs:** Ensure the 14 active CSV files (`seasons.csv`, `circuits.csv`, `constructors.csv`, `drivers.csv`, `status.csv`, `races.csv`, `results.csv`, `sprint_results.csv`, `qualifying.csv`, `lap_times.csv`, `pit_stops.csv`, `driver_standings.csv`, `constructor_standings.csv`, `constructor_results.csv`) are present in the repository root. *(Note: `practice_sessions.csv` contains 2025–2026 records only and is excluded from the MySQL schema.)*

---

## Part 1: MySQL 8.0 Database & Analytical Views

### Step 1.1 — Enable `LOCAL INFILE` in MySQL Workbench

Because `sql/step2_load_and_clean.sql` uses `LOAD DATA LOCAL INFILE` to bulk-load all 14 CSV files:

1. Open **MySQL Workbench 8.0**.
2. Right-click your MySQL 8.0 connection → **Edit Connection**.
3. Open the **Connection** tab → **Advanced** sub-tab.
4. In the **Others:** text box, add the following line and click **Close**:
   ```ini
   OPT_LOCAL_INFILE=1
   ```
5. *(CLI Alternative)* If running via the `mysql` command-line client instead of Workbench, connect with `--local-infile=1`:
   ```powershell
   mysql -u root -p --local-infile=1
   ```

> **Server Privilege Note:** `sql/step2_load_and_clean.sql` executes `SET GLOBAL local_infile = 1;` at line 8. If your MySQL user does not hold `SYSTEM_VARIABLES_ADMIN` / `SUPER` privileges, run `SET GLOBAL local_infile = 1;` once as `root` (or set `local_infile=1` under `[mysqld]` in `my.ini` / `my.cnf`) before running the script.

---

### Step 1.2 — Update Local CSV File Paths in `sql/step2_load_and_clean.sql`

> **IMPORTANT:** Lines **221–307** of `sql/step2_load_and_clean.sql` contain 14 `LOAD DATA LOCAL INFILE` statements with hardcoded local paths pointing to:
> ```text
> C:/Users/shash/Desktop/F1/<filename>.csv
> ```
> **When cloning this repository to another machine or folder**, update all 14 occurrences of `C:/Users/shash/Desktop/F1/` in `sql/step2_load_and_clean.sql` to match your local repository root path.

- Always use **forward slashes (`/`)** in MySQL `LOAD DATA LOCAL INFILE` paths on Windows (e.g., `D:/Projects/F1/seasons.csv`).
- The 14 statements specify `LINES TERMINATED BY '\n'`. Preserve Unix `LF` line endings on the `.csv` files (avoid automatic CRLF conversion on checkout if possible).

---

### Step 1.3 — Run `sql/step2_load_and_clean.sql`

Open `sql/step2_load_and_clean.sql` in MySQL Workbench and execute the entire script (`Ctrl+Shift+Enter`), or run it from the CLI:

```powershell
mysql -u root -p --local-infile=1 < sql/step2_load_and_clean.sql
```

This script performs the following steps automatically:
1. Drops and recreates database `f1_analytics` (`utf8mb4` / `utf8mb4_unicode_ci`) with 14 `InnoDB` tables.
2. Bulk-loads all 14 CSVs, mapping empty CSV fields to SQL `NULL` via `NULLIF(@col, '')`.
3. Filters out 2025–2026 records (`raceId > 1125`, `year >= 2025`, `driverId > 861`, `constructorId > 211`, `circuitId > 77`).
4. Cleans anomalies and adds analytical flags:
   - Repairs `"+-8:13.256"` → `"-8:13.256"` in `results.time` (2024 Austrian GP).
   - Adds `results.is_shared_drive` (`1` for 1950–1964 shared-car drives).
   - Adds `pit_stops.duration_sec` and `pit_stops.is_red_flag_stop` (`milliseconds > 120000`).
   - Lowercases `drivers.driverRef`, upgrades `drivers.url` from `http://` to `https://`, and enforces `NOT NULL` on `dob`, `nationality`, and `url`.
5. Enforces all **24 Foreign Key constraints**.
6. Runs a final `UNION ALL` row-count verification query totaling **698,614 rows**:

| Table | Expected Rows | Table | Expected Rows |
| --- | ---: | --- | ---: |
| `seasons` | 75 | `sprint_results` | 360 |
| `circuits` | 77 | `qualifying` | 10,494 |
| `constructors` | 203 | `lap_times` | 589,097 |
| `drivers` | 814 | `pit_stops` | 11,371 |
| `status` | 136 | `driver_standings` | 34,122 |
| `races` | 1,125 | `constructor_standings` | 13,241 |
| `results` | 25,394 | `constructor_results` | 12,105 |

---

### Step 1.4 — Create Analytical Views (`sql/step3_views.sql`)

Execute `sql/step3_views.sql` in MySQL Workbench or CLI:

```powershell
mysql -u root -p f1_analytics < sql/step3_views.sql
```

Confirm the trailing verification query returns these exact row counts across all 5 views:

| View Name | Expected Rows |
| --- | ---: |
| `vw_race_results_enriched` | 25,394 |
| `vw_season_driver_summary` | 3,085 |
| `vw_season_constructor_summary` | 1,089 |
| `vw_pit_stop_strategy` | 11,371 |
| `vw_qualifying_and_pace_summary` | 10,494 |

---

### Step 1.5 — Run Portfolio Queries (`sql/step3_portfolio_queries.sql`)

Execute `sql/step3_portfolio_queries.sql` to reproduce the 8 analytical result sets (`Q1`–`Q8`):

```powershell
mysql -u root -p f1_analytics < sql/step3_portfolio_queries.sql
```

Queries included:
- **Q1:** Top 15 all-time drivers by wins & win efficiency (min. 50 entries)
- **Q2:** Top 3 constructors per F1 era (`era_win_share_pct` & `DENSE_RANK`)
- **Q3:** Reliability evolution across 75 years by decade
- **Q4:** Top "Sunday Chargers" (highest average `grid_gain`, min. 50 classified starts)
- **Q5:** Teammate qualifying & points comparison (`2014–2024`)
- **Q6:** Fastest pit-stop crews by season (`2011–2024`, excluding red-flag stops)
- **Q7:** Circuit difficulty & overtaking profile (min. 15 races hosted)
- **Q8:** Round-by-round 2021 championship battle trajectory (`max_verstappen` vs. `hamilton`)

---

## Part 2: Microsoft Excel Dashboard & Power Query Refresh

### Step 2.1 — Workbook Layout (`excel/F1_Analytics_Dashboard.xlsx`)

The workbook contains **10 worksheets**:
- **`Executive_Dashboard`**: Pit-wall dashboard with 5 KPI badges, 5 interactive Slicers, and 5 PivotCharts.
- **`KPI Cards`**: Formula-driven KPI staging sheet referencing the Power Query Excel Tables.
- **`Pivot_Drivers`**, **`Pivot_Constructors`**, **`Pivot_Circuits_Strategy`**: 6 PivotTables (`PivotTable1`–`PivotTable6`) backed by the Data Model / query tables.
- **`tbl_RaceResults`**, **`tbl_DriverSeasons`**, **`tbl_ConstructorSeasons`**, **`tbl_PitStops`**, **`tbl_QualiPace`**: 5 Excel Tables populated from the 5 MySQL `vw_*` views.

---

### Step 2.2 — Power Query Refresh Setup (Connector/ODBC & Connector/NET)

The 5 Power Query queries inside `excel/F1_Analytics_Dashboard.xlsx` (`vw_race_results_enriched`, `vw_season_driver_summary`, `vw_season_constructor_summary`, `vw_pit_stop_strategy`, `vw_qualifying_and_pace_summary`) are preconfigured to query the `f1_analytics` schema via an ODBC Data Source Name (`dsn=F1_project`). Choose either option below to refresh live from your local MySQL 8.0 instance:

#### Option A — Refresh via Preconfigured ODBC DSN (`F1_project`)
1. Install **MySQL Connector/ODBC** (ensure bitness matches Excel—typically **64-bit**).
2. Open **ODBC Data Source Administrator (64-bit)** from the Windows Start menu.
3. Under **User DSN** (or **System DSN**), click **Add...**, select **MySQL ODBC 8.0 Unicode Driver** (or 9.x Unicode Driver), and click **Finish**.
4. Configure the DSN with:
   - **Data Source Name:** `F1_project` *(must match the DSN name referenced in the workbook queries)*
   - **TCP/IP Server:** `localhost` (or `127.0.0.1`), **Port:** `3306`
   - **User / Password:** Your MySQL credentials
   - **Database:** `f1_analytics`
5. Click **Test** to verify connectivity, then **OK**.

#### Option B — Refresh via MySQL Connector/NET (`MySQL.Database`)
If you prefer Excel's native MySQL connector powered by **MySQL Connector/NET**:
1. Install **MySQL Connector/NET** from the official MySQL downloads page and restart Microsoft Excel.
2. Verify **Data → Get Data → From Database → From MySQL Database** is available.
3. Open `excel/F1_Analytics_Dashboard.xlsx`, go to **Data → Queries & Connections**, right-click each of the 5 `vw_*` queries → **Edit**.
4. In the Power Query Editor, open **Home → Advanced Editor** and replace the `Odbc.DataSource("dsn=F1_project", ...)` source step with `MySQL.Database("localhost:3306", "f1_analytics")` pointing to the corresponding `vw_*` view, then **Close & Load**.

#### Running the Refresh
1. Open `excel/F1_Analytics_Dashboard.xlsx`. If a security banner appears, click **Enable Content**.
2. Go to **Data → Refresh All** (enter your MySQL credentials if prompted on first refresh).
3. Wait for all 5 Power Query table refreshes and PivotCache updates to finish in the status bar. *(Tip: Run **Refresh All** a second time if PivotTables refreshed before background table downloads completed, or uncheck **Enable background refresh** under each query's **Connection Properties**.)*

---

### Step 2.3 — Using Slicers & KPIs

#### Interactive Slicers
- On **`Executive_Dashboard`**, use the **5 cross-connected Slicers** (`f1_era`, `decade`, `circuit_country`, `constructor_name`, `season_year`). Every slicer on this sheet filters all 6 PivotTables (`PivotTable1`–`PivotTable6`) and all 5 PivotCharts simultaneously.
- Use **Multi-Select** (or `Ctrl` + click) to compare multiple eras, decades, or teams, and click the **Clear Filter** icon in a slicer header to reset to the full 1950–2024 dataset.
- Additional worksheet-level slicers are available on **`Pivot_Drivers`** (`f1_era`, `decade`, `circuit_country`, `constructor_name`) and **`Pivot_Circuits_Strategy`** (`season_year`, plus `driver_name` linked to `PivotTable6` for driver-level pit-stop filtering).

#### Headline KPIs (`KPI Cards` & `Executive_Dashboard`)
The **`KPI Cards`** worksheet computes the 5 headline metrics dynamically from the refreshed Excel Tables:

| Cell | Metric | Formula | 1950–2024 Value |
| --- | --- | --- | ---: |
| `B4` | **Seasons Covered** | `=MAX(vw_season_driver_summary[season_year])-MIN(vw_season_driver_summary[season_year])+1` | **75** |
| `E4` | **Total Grands Prix** | `=COUNT(UNIQUE(vw_race_results_enriched[raceId]))` | **1,125** |
| `B8` | **Total Race Entries** | `=COUNTA(vw_race_results_enriched[resultId])` | **25,394** |
| `E8` | **Classified Finish Rate** | `=(COUNTIFS(vw_race_results_enriched[status_category],"Finished")+COUNTIFS(vw_race_results_enriched[status_category],"Lapped"))/COUNTA(vw_race_results_enriched[resultId])` | **59.7%** |
| `H4` | **Avg Clean Pit Stop (2011–2024)** | `=AVERAGEIF(vw_pit_stop_strategy[is_red_flag_stop],0,vw_pit_stop_strategy[duration_sec])` | **24.63 s** |

> **Note:** On `Executive_Dashboard`, the 5 KPI badge cards display these baseline 1950–2024 summary values (`75`, `1125`, `25394`, `59.7%`, `24.62S`). If you extend the underlying MySQL data beyond 2024 and refresh Power Query, check the **`KPI Cards`** tab for the newly calculated figures (and update the badge shapes on `Executive_Dashboard` if needed).

---

## Troubleshooting

| Symptom | Likely Cause | Fix |
| --- | --- | --- |
| `ERROR 3948: Loading local data is disabled` | Client or server `local_infile` disabled | Add `OPT_LOCAL_INFILE=1` in Workbench **Advanced → Others** and ensure `SET GLOBAL local_infile = 1;` succeeded |
| `File 'C:/Users/shash/Desktop/F1/...' not found` | Script still references original author's path | Replace `C:/Users/shash/Desktop/F1/` in `sql/step2_load_and_clean.sql` (lines 221–307) with your local repo path using forward slashes |
| Excel Power Query `DataSource.NotFound` / DSN error | Missing `F1_project` 64-bit ODBC DSN | Create the 64-bit `F1_project` ODBC DSN pointing to `f1_analytics`, or update queries to `MySQL.Database` with Connector/NET |
| `#NAME?` in `'KPI Cards'!E4` | Excel version older than 2021 / M365 | `UNIQUE()` requires Excel 2021, Excel for the web, or Microsoft 365 |
