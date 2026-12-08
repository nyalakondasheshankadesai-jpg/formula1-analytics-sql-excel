# Formula 1 (1950–2024) SQL + Excel Data Analysis Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. *(Note: This plan is also structured as a complete step-by-step DIY guide so you can run each task directly yourself.)*

**Goal:** Clean and filter the Formula 1 dataset to 1950–2024 (1,125 races across 14 active CSVs), load it into a relational MySQL 8.0 database (`f1_analytics`), build 5 Pivot-ready SQL views and 8 analytical SQL queries, and construct a multi-tab Excel workbook (`excel/F1_Analytics_Dashboard.xlsx`) with native PivotTables, Slicers, PivotCharts, and an Executive Dashboard.

**Architecture:** Python 3.13 cleans and filters the untouched raw CSVs into `data/cleaned/` (converting `""` to empty markers, fixing `"+-8:13.256"`, normalizing pit-stop durations, pruning 2025–2026 records and empty `practice_sessions.csv`). MySQL 8.0 (`mysql.exe`) enforces 14 typed InnoDB tables with Primary/Foreign Keys and produces 5 denormalized SQL views exported to `data/sql_exports/`. Microsoft Excel (via `openpyxl` + native Excel UI or `win32com`) consumes those clean tables to power interactive PivotTables, Slicers, PivotCharts, and the Executive Dashboard.

**Tech Stack:** Python 3.13 (`csv`, `openpyxl`, `pandas`), MySQL Server 8.0 (`mysql.exe`), Microsoft Excel (Office 16+, PivotTables, Slicers, PivotCharts, Power Query / ODBC).

## Global Constraints

- Preserve all 15 original 1950–2026 CSVs untouched in `c:\Users\shash\Desktop\F1\*.csv`.
- Remove all 2025–2026 records (`year > 2024`, `raceId > 1125`), resulting in **14 active tables** (698,614 rows total) and excluding `practice_sessions.csv` (0 rows for 1950–2024).
- Never hardcode MySQL passwords in scripts or SQL files; read `F1_MYSQL_USER` / `F1_MYSQL_PASSWORD` from environment variables or prompt securely via `getpass` and pass via subprocess `MYSQL_PWD`.
- Write cleaned CSVs using UTF-8 and `\n` (`lineterminator="\n"`) so MySQL `LOAD DATA LOCAL INFILE` never leaves trailing `\r` characters on Windows.
- Ensure all SQL `GROUP BY` statements comply with MySQL 8.0 `ONLY_FULL_GROUP_BY` mode.
- Target Excel output path: `c:\Users\shash\Desktop\F1\excel\F1_Analytics_Dashboard.xlsx` with 10 tabs and 0 formula errors (`#REF!`, `#NAME?`, `#VALUE!`, `#DIV/0!`).

---

### Task 1: Clean & Filter CSV Files to 1950–2024

**Files:**
- Create: `c:\Users\shash\Desktop\F1\scripts\clean_data.py`
- Output: `c:\Users\shash\Desktop\F1\data\cleaned\*.csv` (14 files) and `c:\Users\shash\Desktop\F1\data\cleaned\cleaning_summary.json`

**Interfaces:**
- Consumes: 15 original CSVs in `c:\Users\shash\Desktop\F1\`
- Produces: 14 cleaned CSVs in `c:\Users\shash\Desktop\F1\data\cleaned\` matching exact expected row counts (`seasons`: 75, `circuits`: 77, `constructors`: 203, `drivers`: 814, `status`: 136, `races`: 1,125, `results`: 25,394, `sprint_results`: 360, `qualifying`: 10,494, `lap_times`: 589,097, `pit_stops`: 11,371, `driver_standings`: 34,122, `constructor_standings`: 13,241, `constructor_results`: 12,105).

- [ ] **Step 1: Create project folders**

Run in PowerShell from `c:\Users\shash\Desktop\F1`:
```powershell
New-Item -ItemType Directory -Force -Path data\cleaned, data\sql_exports, sql, scripts, excel, docs | Out-Null
```
Expected: Directories `data\cleaned`, `data\sql_exports`, `sql`, `scripts`, `excel`, `docs` exist.

- [ ] **Step 2: Create `scripts\clean_data.py`**

Save the following code to `c:\Users\shash\Desktop\F1\scripts\clean_data.py`:

```python
import csv
import json
from collections import Counter
from pathlib import Path

ROOT_DIR = Path(r"c:\Users\shash\Desktop\F1")
OUT_DIR = ROOT_DIR / "data" / "cleaned"

EXPECTED_COUNTS = {
    "seasons.csv": 75,
    "circuits.csv": 77,
    "constructors.csv": 203,
    "drivers.csv": 814,
    "status.csv": 136,
    "races.csv": 1125,
    "results.csv": 25394,
    "sprint_results.csv": 360,
    "qualifying.csv": 10494,
    "lap_times.csv": 589097,
    "pit_stops.csv": 11371,
    "driver_standings.csv": 34122,
    "constructor_standings.csv": 13241,
    "constructor_results.csv": 12105,
}


def read_csv(name: str) -> tuple[list[str], list[dict[str, str]]]:
    path = ROOT_DIR / name
    with path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        rows = [{k: v.strip() for k, v in row.items()} for row in reader]
        return list(reader.fieldnames or []), rows


def write_csv(name: str, fieldnames: list[str], rows: list[dict[str, str]]) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    path = OUT_DIR / name
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    summary: dict[str, dict[str, int | str]] = {}

    # 1. Seasons (1950-2024)
    seasons_cols, seasons_raw = read_csv("seasons.csv")
    seasons_clean = [r for r in seasons_raw if int(r["year"]) <= 2024]
    write_csv("seasons.csv", seasons_cols, seasons_clean)
    summary["seasons.csv"] = {"raw": len(seasons_raw), "cleaned": len(seasons_clean)}

    # 2. Races (1950-2024)
    races_cols, races_raw = read_csv("races.csv")
    races_clean = [r for r in races_raw if int(r["year"]) <= 2024]
    keep_race_ids = {r["raceId"] for r in races_clean}
    write_csv("races.csv", races_cols, races_clean)
    summary["races.csv"] = {"raw": len(races_raw), "cleaned": len(races_clean)}

    # 3. Results: filter <=2024, fix "+-8:13.256", add is_shared_drive
    res_cols, res_raw = read_csv("results.csv")
    res_kept = [r for r in res_raw if r["raceId"] in keep_race_ids]
    pair_counts = Counter((r["raceId"], r["driverId"]) for r in res_kept)
    fixed_intervals = 0
    for r in res_kept:
        if r["time"].startswith("+-"):
            r["time"] = "-" + r["time"][2:]
            fixed_intervals += 1
        r["is_shared_drive"] = "1" if pair_counts[(r["raceId"], r["driverId"])] > 1 else "0"
    res_out_cols = res_cols + ["is_shared_drive"]
    write_csv("results.csv", res_out_cols, res_kept)
    summary["results.csv"] = {
        "raw": len(res_raw),
        "cleaned": len(res_kept),
        "fixed_intervals": fixed_intervals,
        "shared_drive_rows": sum(1 for r in res_kept if r["is_shared_drive"] == "1"),
    }

    # 4. Pit stops: filter <=2024, add duration_sec & is_red_flag_stop
    ps_cols, ps_raw = read_csv("pit_stops.csv")
    ps_kept = [r for r in ps_raw if r["raceId"] in keep_race_ids]
    for r in ps_kept:
        ms = int(r["milliseconds"])
        r["duration_sec"] = f"{ms / 1000.0:.3f}"
        r["is_red_flag_stop"] = "1" if ms > 120000 else "0"
    write_csv("pit_stops.csv", ps_cols + ["duration_sec", "is_red_flag_stop"], ps_kept)
    summary["pit_stops.csv"] = {"raw": len(ps_raw), "cleaned": len(ps_kept)}

    # 5. Remaining race-linked fact tables
    simple_fact_files = [
        "sprint_results.csv",
        "qualifying.csv",
        "lap_times.csv",
        "driver_standings.csv",
        "constructor_standings.csv",
        "constructor_results.csv",
    ]
    kept_tables: dict[str, list[dict[str, str]]] = {
        "results.csv": res_kept,
        "pit_stops.csv": ps_kept,
    }
    for fn in simple_fact_files:
        cols, raw_rows = read_csv(fn)
        kept = [r for r in raw_rows if r["raceId"] in keep_race_ids]
        write_csv(fn, cols, kept)
        kept_tables[fn] = kept
        summary[fn] = {"raw": len(raw_rows), "cleaned": len(kept)}

    # Note excluded 2025-2026-only practice_sessions.csv
    _, practice_raw = read_csv("practice_sessions.csv")
    summary["practice_sessions.csv"] = {
        "raw": len(practice_raw),
        "cleaned": 0,
        "note": "Excluded: 100% of rows belong to 2025-2026.",
    }

    # 6. Prune dimension tables to entities referenced in 1950-2024
    used_driver_ids = set()
    used_constructor_ids = set()
    for fn in ("results.csv", "sprint_results.csv", "qualifying.csv"):
        for r in kept_tables[fn]:
            used_driver_ids.add(r["driverId"])
            used_constructor_ids.add(r["constructorId"])
    for r in kept_tables["driver_standings.csv"]:
        used_driver_ids.add(r["driverId"])
    for r in kept_tables["constructor_standings.csv"] + kept_tables["constructor_results.csv"]:
        used_constructor_ids.add(r["constructorId"])
    for r in kept_tables["lap_times.csv"] + kept_tables["pit_stops.csv"]:
        used_driver_ids.add(r["driverId"])

    drv_cols, drv_raw = read_csv("drivers.csv")
    drv_clean = []
    for r in drv_raw:
        if r["driverId"] in used_driver_ids:
            r["driverRef"] = r["driverRef"].lower()
            if r["url"].startswith("http://"):
                r["url"] = "https://" + r["url"][len("http://"):]
            drv_clean.append(r)
    write_csv("drivers.csv", drv_cols, drv_clean)
    summary["drivers.csv"] = {"raw": len(drv_raw), "cleaned": len(drv_clean)}

    cons_cols, cons_raw = read_csv("constructors.csv")
    cons_clean = [r for r in cons_raw if r["constructorId"] in used_constructor_ids]
    write_csv("constructors.csv", cons_cols, cons_clean)
    summary["constructors.csv"] = {"raw": len(cons_raw), "cleaned": len(cons_clean)}

    used_circuit_ids = {r["circuitId"] for r in races_clean}
    circ_cols, circ_raw = read_csv("circuits.csv")
    circ_clean = [r for r in circ_raw if r["circuitId"] in used_circuit_ids]
    write_csv("circuits.csv", circ_cols, circ_clean)
    summary["circuits.csv"] = {"raw": len(circ_raw), "cleaned": len(circ_clean)}

    stat_cols, stat_raw = read_csv("status.csv")
    write_csv("status.csv", stat_cols, stat_raw)
    summary["status.csv"] = {"raw": len(stat_raw), "cleaned": len(stat_raw)}

    # 7. Assertions
    for fn, expected in EXPECTED_COUNTS.items():
        actual = summary[fn]["cleaned"]
        assert actual == expected, f"{fn}: expected {expected}, got {actual}"

    assert all(r["dob"] and r["nationality"] and r["url"] for r in drv_clean), "Missing driver bio!"
    assert not any("+- " in r["time"] or "+-" in r["time"] for r in res_kept), "Malformed interval remains!"

    (OUT_DIR / "cleaning_summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print("Cleaning succeeded! All 14 active CSVs verified in:", OUT_DIR)
    for fn in EXPECTED_COUNTS:
        print(f"  {fn:28s} {summary[fn]['cleaned']:8,d} rows")


if __name__ == "__main__":
    main()
```

- [ ] **Step 3: Run `clean_data.py` and verify output**

Run:
```powershell
python scripts\clean_data.py
```
Expected: Prints `Cleaning succeeded! All 14 active CSVs verified in: c:\Users\shash\Desktop\F1\data\cleaned` and exits with code 0.

---

### Task 2: Create MySQL 8.0 Schema & Load Cleaned Data

**Files:**
- Create: `c:\Users\shash\Desktop\F1\sql\01_schema.sql`
- Create: `c:\Users\shash\Desktop\F1\sql\02_load_data.sql`
- Create: `c:\Users\shash\Desktop\F1\scripts\load_mysql.py`

**Interfaces:**
- Consumes: 14 CSVs in `c:\Users\shash\Desktop\F1\data\cleaned\`
- Produces: MySQL database `f1_analytics` with 14 populated InnoDB tables (698,614 rows total)

- [ ] **Step 1: Create `sql\01_schema.sql`**

Save to `c:\Users\shash\Desktop\F1\sql\01_schema.sql`:

```sql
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
    dob DATE NOT NULL,
    nationality VARCHAR(64) NOT NULL,
    url VARCHAR(255) NOT NULL,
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
    KEY idx_races_circuit (circuitId),
    CONSTRAINT fk_races_season FOREIGN KEY (`year`) REFERENCES seasons (`year`),
    CONSTRAINT fk_races_circuit FOREIGN KEY (circuitId) REFERENCES circuits (circuitId)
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
    is_shared_drive TINYINT(1) NOT NULL,
    PRIMARY KEY (resultId),
    KEY idx_results_race_driver (raceId, driverId),
    KEY idx_results_constructor (constructorId),
    KEY idx_results_status (statusId),
    CONSTRAINT fk_results_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_results_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    CONSTRAINT fk_results_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    CONSTRAINT fk_results_status FOREIGN KEY (statusId) REFERENCES status (statusId)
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
    UNIQUE KEY uq_sprint_race_driver (raceId, driverId),
    CONSTRAINT fk_sprint_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_sprint_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    CONSTRAINT fk_sprint_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId),
    CONSTRAINT fk_sprint_status FOREIGN KEY (statusId) REFERENCES status (statusId)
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
    UNIQUE KEY uq_qualifying_race_driver (raceId, driverId),
    CONSTRAINT fk_qualifying_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_qualifying_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId),
    CONSTRAINT fk_qualifying_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
) ENGINE=InnoDB;

CREATE TABLE lap_times (
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    lap TINYINT UNSIGNED NOT NULL,
    position TINYINT UNSIGNED NULL,
    `time` VARCHAR(16) NOT NULL,
    milliseconds INT UNSIGNED NOT NULL,
    PRIMARY KEY (raceId, driverId, lap),
    CONSTRAINT fk_laptimes_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_laptimes_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
) ENGINE=InnoDB;

CREATE TABLE pit_stops (
    raceId SMALLINT UNSIGNED NOT NULL,
    driverId SMALLINT UNSIGNED NOT NULL,
    stop TINYINT UNSIGNED NOT NULL,
    lap TINYINT UNSIGNED NOT NULL,
    `time` TIME NOT NULL,
    duration VARCHAR(16) NOT NULL,
    milliseconds INT UNSIGNED NOT NULL,
    duration_sec DECIMAL(10,3) NOT NULL,
    is_red_flag_stop TINYINT(1) NOT NULL,
    PRIMARY KEY (raceId, driverId, stop),
    CONSTRAINT fk_pitstops_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_pitstops_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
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
    UNIQUE KEY uq_ds_race_driver (raceId, driverId),
    CONSTRAINT fk_ds_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_ds_driver FOREIGN KEY (driverId) REFERENCES drivers (driverId)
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
    UNIQUE KEY uq_cs_race_constructor (raceId, constructorId),
    CONSTRAINT fk_cs_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_cs_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
) ENGINE=InnoDB;

CREATE TABLE constructor_results (
    constructorResultsId INT UNSIGNED NOT NULL,
    raceId SMALLINT UNSIGNED NOT NULL,
    constructorId SMALLINT UNSIGNED NOT NULL,
    points DECIMAL(6,2) NOT NULL,
    status VARCHAR(4) NULL,
    PRIMARY KEY (constructorResultsId),
    UNIQUE KEY uq_cr_race_constructor (raceId, constructorId),
    CONSTRAINT fk_cr_race FOREIGN KEY (raceId) REFERENCES races (raceId),
    CONSTRAINT fk_cr_constructor FOREIGN KEY (constructorId) REFERENCES constructors (constructorId)
) ENGINE=InnoDB;
```

- [ ] **Step 2: Create `sql\02_load_data.sql`**

Save to `c:\Users\shash\Desktop\F1\sql\02_load_data.sql`:

```sql
USE f1_analytics;

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/seasons.csv'
INTO TABLE seasons
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(`year`, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/circuits.csv'
INTO TABLE circuits
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(circuitId, circuitRef, name, location, country, lat, lng, alt, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/constructors.csv'
INTO TABLE constructors
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(constructorId, constructorRef, name, nationality, url);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/drivers.csv'
INTO TABLE drivers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(driverId, driverRef, @number, @code, forename, surname, dob, nationality, url)
SET
    number = NULLIF(@number, ''),
    code = NULLIF(@code, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/status.csv'
INTO TABLE status
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(statusId, status);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/races.csv'
INTO TABLE races
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(raceId, `year`, round, circuitId, name, `date`, @time, url,
 @fp1_date, @fp1_time, @fp2_date, @fp2_time, @fp3_date, @fp3_time,
 quali_date, @quali_time, @sprint_date, @sprint_time)
SET
    `time` = NULLIF(@time, ''),
    fp1_date = NULLIF(@fp1_date, ''),
    fp1_time = NULLIF(@fp1_time, ''),
    fp2_date = NULLIF(@fp2_date, ''),
    fp2_time = NULLIF(@fp2_time, ''),
    fp3_date = NULLIF(@fp3_date, ''),
    fp3_time = NULLIF(@fp3_time, ''),
    quali_time = NULLIF(@quali_time, ''),
    sprint_date = NULLIF(@sprint_date, ''),
    sprint_time = NULLIF(@sprint_time, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/results.csv'
INTO TABLE results
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(resultId, raceId, driverId, constructorId, @number, grid, @position, positionText,
 positionOrder, points, laps, @time, @milliseconds, @fastestLap, @rank,
 @fastestLapTime, @fastestLapSpeed, statusId, is_shared_drive)
SET
    number = NULLIF(@number, ''),
    position = NULLIF(@position, ''),
    `time` = NULLIF(@time, ''),
    milliseconds = NULLIF(@milliseconds, ''),
    fastestLap = NULLIF(@fastestLap, ''),
    `rank` = NULLIF(@rank, ''),
    fastestLapTime = NULLIF(@fastestLapTime, ''),
    fastestLapSpeed = NULLIF(@fastestLapSpeed, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/sprint_results.csv'
INTO TABLE sprint_results
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(resultId, raceId, driverId, constructorId, number, grid, @position, positionText,
 positionOrder, points, laps, @time, @milliseconds, @fastestLap, @fastestLapTime, statusId)
SET
    position = NULLIF(@position, ''),
    `time` = NULLIF(@time, ''),
    milliseconds = NULLIF(@milliseconds, ''),
    fastestLap = NULLIF(@fastestLap, ''),
    fastestLapTime = NULLIF(@fastestLapTime, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/qualifying.csv'
INTO TABLE qualifying
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(qualifyId, raceId, driverId, constructorId, number, @position, @q1, @q2, @q3)
SET
    position = NULLIF(@position, ''),
    q1 = NULLIF(@q1, ''),
    q2 = NULLIF(@q2, ''),
    q3 = NULLIF(@q3, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/lap_times.csv'
INTO TABLE lap_times
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(raceId, driverId, lap, @position, `time`, milliseconds)
SET
    position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/pit_stops.csv'
INTO TABLE pit_stops
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(raceId, driverId, stop, lap, `time`, duration, milliseconds, duration_sec, is_red_flag_stop);

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/driver_standings.csv'
INTO TABLE driver_standings
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(driverStandingsId, raceId, driverId, points, @position, positionText, wins)
SET
    position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/constructor_standings.csv'
INTO TABLE constructor_standings
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(constructorStandingsId, raceId, constructorId, points, @position, positionText, wins)
SET
    position = NULLIF(@position, '');

LOAD DATA LOCAL INFILE 'C:/Users/shash/Desktop/F1/data/cleaned/constructor_results.csv'
INTO TABLE constructor_results
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(constructorResultsId, raceId, constructorId, points, @status)
SET
    status = NULLIF(@status, '');
```

- [ ] **Step 3: Create `scripts\load_mysql.py` (orchestrates schema, load, verification, and view export)**

Save to `c:\Users\shash\Desktop\F1\scripts\load_mysql.py`:

```python
import csv
import getpass
import os
import subprocess
from pathlib import Path

ROOT_DIR = Path(r"c:\Users\shash\Desktop\F1")
MYSQL_EXE = r"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
EXPORT_DIR = ROOT_DIR / "data" / "sql_exports"

EXPECTED_TABLES = {
    "seasons": 75,
    "circuits": 77,
    "constructors": 203,
    "drivers": 814,
    "status": 136,
    "races": 1125,
    "results": 25394,
    "sprint_results": 360,
    "qualifying": 10494,
    "lap_times": 589097,
    "pit_stops": 11371,
    "driver_standings": 34122,
    "constructor_standings": 13241,
    "constructor_results": 12105,
}

VIEWS = [
    "vw_race_results_enriched",
    "vw_season_driver_summary",
    "vw_season_constructor_summary",
    "vw_pit_stop_strategy",
    "vw_qualifying_and_pace_summary",
]


def run_mysql(sql_text: str | None, env: dict[str, str], host: str, port: str, user: str, database: str | None = None, local_infile: bool = False) -> str:
    cmd = [MYSQL_EXE, f"-h{host}", f"-P{port}", f"-u{user}", "--default-character-set=utf8mb4", "--batch", "--raw"]
    if local_infile:
        cmd.append("--local-infile=1")
    if database:
        cmd.append(database)
    proc = subprocess.run(cmd, input=sql_text, text=True, capture_output=True, env=env, encoding="utf-8")
    if proc.returncode != 0:
        raise RuntimeError(f"MySQL command failed:\n{proc.stderr}")
    return proc.stdout


def main() -> None:
    host = os.environ.get("F1_MYSQL_HOST", "localhost")
    port = os.environ.get("F1_MYSQL_PORT", "3306")
    user = os.environ.get("F1_MYSQL_USER") or input("MySQL username [root]: ").strip() or "root"
    password = os.environ.get("F1_MYSQL_PASSWORD") or getpass.getpass(f"MySQL password for {user}@{host}: ")

    env = os.environ.copy()
    env["MYSQL_PWD"] = password

    print("1/5 Enabling local_infile on MySQL server...")
    run_mysql("SET GLOBAL local_infile = 1;", env, host, port, user)

    print("2/5 Creating f1_analytics schema...")
    schema_sql = (ROOT_DIR / "sql" / "01_schema.sql").read_text(encoding="utf-8")
    run_mysql(schema_sql, env, host, port, user)

    print("3/5 Bulk loading 14 cleaned CSVs (698,614 rows)...")
    load_sql = (ROOT_DIR / "sql" / "02_load_data.sql").read_text(encoding="utf-8")
    run_mysql(load_sql, env, host, port, user, database="f1_analytics", local_infile=True)

    print("4/5 Verifying exact MySQL row counts...")
    count_sql = " UNION ALL ".join(f"SELECT '{t}' AS tbl, COUNT(*) AS cnt FROM {t}" for t in EXPECTED_TABLES) + ";"
    out = run_mysql(count_sql, env, host, port, user, database="f1_analytics")
    lines = [ln.split("\t") for ln in out.strip().splitlines()[1:]]
    for tbl, cnt_str in lines:
        cnt = int(cnt_str)
        assert cnt == EXPECTED_TABLES[tbl], f"{tbl}: expected {EXPECTED_TABLES[tbl]}, got {cnt}"
        print(f"  {tbl:24s}: {cnt:8,d} rows OK")

    views_path = ROOT_DIR / "sql" / "03_analytics_views.sql"
    if views_path.exists():
        print("5/5 Creating analytical views and exporting to data/sql_exports/...")
        run_mysql(views_path.read_text(encoding="utf-8"), env, host, port, user, database="f1_analytics")
        EXPORT_DIR.mkdir(parents=True, exist_ok=True)
        for v in VIEWS:
            tsv = run_mysql(f"SELECT * FROM {v};", env, host, port, user, database="f1_analytics")
            rows = [line.split("\t") for line in tsv.splitlines() if line]
            csv_path = EXPORT_DIR / f"{v}.csv"
            with csv_path.open("w", encoding="utf-8", newline="") as f:
                writer = csv.writer(f, lineterminator="\n")
                for row in rows:
                    writer.writerow(["" if cell == "NULL" else cell for cell in row])
            print(f"  Exported {v:32s}: {len(rows) - 1:6,d} rows -> {csv_path.name}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 4: Run `load_mysql.py` after creating `03_analytics_views.sql` (or run now to verify Tasks 2 load)**

Run (after Task 3 Step 1 creates `03_analytics_views.sql`, or right now for Steps 1–4 of the loader):
```powershell
python scripts\load_mysql.py
```
Expected: All 14 tables print `OK` with exact row counts (`seasons: 75` through `lap_times: 589,097`).

---

### Task 3: Create Pivot-Ready Views (`03_analytics_views.sql`) & Portfolio Queries (`04_portfolio_queries.sql`)

**Files:**
- Create: `c:\Users\shash\Desktop\F1\sql\03_analytics_views.sql`
- Create: `c:\Users\shash\Desktop\F1\sql\04_portfolio_queries.sql`

**Interfaces:**
- Consumes: 14 MySQL tables in `f1_analytics`
- Produces: 5 SQL views exported to `data\sql_exports\vw_*.csv`

- [ ] **Step 1: Create `sql\03_analytics_views.sql`**

Save to `c:\Users\shash\Desktop\F1\sql\03_analytics_views.sql`:

```sql
USE f1_analytics;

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
        season_year,
        decade,
        f1_era,
        driverId,
        driver_name,
        driver_nationality,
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
    a.season_year,
    a.decade,
    a.f1_era,
    a.driverId,
    a.driver_name,
    a.driver_nationality,
    a.race_entries,
    a.wins,
    a.podiums,
    a.poles,
    a.classified_finishes,
    a.mechanical_dnfs,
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
        season_year,
        decade,
        f1_era,
        constructorId,
        constructor_name,
        constructor_nationality,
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
    a.season_year,
    a.decade,
    a.f1_era,
    a.constructorId,
    a.constructor_name,
    a.constructor_nationality,
    a.car_entries,
    a.wins,
    a.podiums,
    a.poles,
    a.classified_finishes,
    a.mechanical_dnfs,
    ROUND(100.0 * a.classified_finishes / NULLIF(a.car_entries, 0), 2) AS finish_rate_pct,
    ROUND(100.0 * a.mechanical_dnfs / NULLIF(a.car_entries, 0), 2) AS mechanical_dnf_rate_pct,
    COALESCE(fcs.champ_points, a.race_points_sum) AS season_points,
    fcs.champ_position
FROM con_season_agg a
LEFT JOIN final_cs fcs
  ON a.season_year = fcs.season_year AND a.constructorId = fcs.constructorId;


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
    q.q1,
    q.q2,
    q.q3,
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
```

- [ ] **Step 2: Create `sql\04_portfolio_queries.sql` (8 runnable analytical SQL queries)**

Save to `c:\Users\shash\Desktop\F1\sql\04_portfolio_queries.sql`:

```sql
USE f1_analytics;

-- Q1: All-time driver win efficiency (min 50 race entries)
SELECT
    driver_name,
    driver_nationality,
    COUNT(*) AS race_entries,
    SUM(is_win) AS wins,
    SUM(is_podium) AS podiums,
    SUM(is_pole) AS poles,
    ROUND(100.0 * SUM(is_win) / COUNT(*), 2) AS win_pct,
    ROUND(100.0 * SUM(is_podium) / COUNT(*), 2) AS podium_pct
FROM vw_race_results_enriched
GROUP BY driverId, driver_name, driver_nationality
HAVING COUNT(*) >= 50
ORDER BY wins DESC, win_pct DESC
LIMIT 15;

-- Q2: Constructor dominance share within each F1 era
WITH era_wins AS (
    SELECT
        f1_era,
        constructor_name,
        SUM(is_win) AS wins,
        SUM(points) AS total_points
    FROM vw_race_results_enriched
    GROUP BY f1_era, constructor_name
),
ranked_era AS (
    SELECT
        f1_era,
        constructor_name,
        wins,
        total_points,
        ROUND(100.0 * wins / NULLIF(SUM(wins) OVER (PARTITION BY f1_era), 0), 2) AS era_win_share_pct,
        DENSE_RANK() OVER (PARTITION BY f1_era ORDER BY wins DESC, total_points DESC) AS era_rank
    FROM era_wins
    WHERE wins > 0
)
SELECT
    f1_era,
    constructor_name,
    wins,
    total_points,
    era_win_share_pct,
    era_rank
FROM ranked_era
WHERE era_rank <= 3
ORDER BY f1_era, era_rank;

-- Q3: Reliability evolution across 75 years (by decade)
SELECT
    decade,
    COUNT(*) AS total_entries,
    ROUND(100.0 * SUM(CASE WHEN status_category IN ('Finished','Lapped') THEN 1 ELSE 0 END) / COUNT(*), 2) AS classified_pct,
    ROUND(100.0 * SUM(CASE WHEN status_category = 'Mechanical / Technical' THEN 1 ELSE 0 END) / COUNT(*), 2) AS mechanical_dnf_pct,
    ROUND(100.0 * SUM(CASE WHEN status_category = 'Accident / Incident' THEN 1 ELSE 0 END) / COUNT(*), 2) AS incident_dnf_pct
FROM vw_race_results_enriched
GROUP BY decade
ORDER BY decade;

-- Q4: Best "Sunday Chargers" (highest avg grid-to-finish gain, min 50 classified starts)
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

-- Q5: Teammate qualifying & points battle (Turbo-Hybrid & Ground-Effect 2014-2024)
WITH teammate_stats AS (
    SELECT
        season_year,
        constructor_name,
        driver_name,
        SUM(race_points) AS season_points,
        ROUND(AVG(quali_position), 2) AS avg_quali_pos,
        COUNT(*) AS races_qualified
    FROM vw_qualifying_and_pace_summary
    WHERE season_year >= 2014 AND quali_position IS NOT NULL
    GROUP BY season_year, constructor_name, driver_name
    HAVING COUNT(*) >= 10
)
SELECT
    season_year,
    constructor_name,
    driver_name,
    season_points,
    avg_quali_pos,
    RANK() OVER (PARTITION BY season_year, constructor_name ORDER BY season_points DESC) AS team_points_rank
FROM teammate_stats
ORDER BY season_year DESC, constructor_name, team_points_rank;

-- Q6: Fastest pit-stop teams per season (2011-2024, excluding red-flag stops)
SELECT
    season_year,
    constructor_name,
    COUNT(*) AS clean_stops,
    ROUND(AVG(duration_sec), 3) AS avg_pit_sec,
    ROUND(MIN(duration_sec), 3) AS fastest_pit_sec,
    DENSE_RANK() OVER (PARTITION BY season_year ORDER BY AVG(duration_sec) ASC) AS team_speed_rank
FROM vw_pit_stop_strategy
WHERE is_red_flag_stop = 0 AND constructor_name IS NOT NULL
GROUP BY season_year, constructor_name
HAVING COUNT(*) >= 20
ORDER BY season_year DESC, team_speed_rank ASC;

-- Q7: Circuit difficulty & overtaking profile (min 15 Grands Prix)
SELECT
    circuit_name,
    circuit_country,
    COUNT(DISTINCT raceId) AS races_hosted,
    ROUND(100.0 * SUM(CASE WHEN status_category NOT IN ('Finished','Lapped') THEN 1 ELSE 0 END) / COUNT(*), 2) AS dnf_rate_pct,
    ROUND(AVG(grid_gain), 2) AS avg_grid_gain,
    ROUND(100.0 * SUM(CASE WHEN grid = 1 AND finish_position = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(is_pole), 0), 2) AS pole_to_win_pct
FROM vw_race_results_enriched
GROUP BY circuitId, circuit_name, circuit_country
HAVING COUNT(DISTINCT raceId) >= 15
ORDER BY dnf_rate_pct DESC;

-- Q8: Round-by-round cumulative championship trajectory (2021 title battle)
SELECT
    r.round,
    r.name AS grand_prix,
    CONCAT(d.forename, ' ', d.surname) AS driver_name,
    ds.points AS cumulative_points,
    ds.wins AS cumulative_wins,
    ds.position AS standing_pos
FROM driver_standings ds
JOIN races r ON ds.raceId = r.raceId
JOIN drivers d ON ds.driverId = d.driverId
WHERE r.`year` = 2021
  AND d.driverRef IN ('max_verstappen', 'hamilton')
ORDER BY r.round, ds.position;
```

- [ ] **Step 3: Execute `load_mysql.py` to load MySQL, create all 5 views, and export `data/sql_exports/*.csv`**

Run:
```powershell
python scripts\load_mysql.py
```
Expected: All 14 tables pass exact row-count checks, and 5 CSV files are written to `c:\Users\shash\Desktop\F1\data\sql_exports\`.

- [ ] **Step 4: Run `04_portfolio_queries.sql` to verify all 8 queries succeed**

Run in PowerShell (you will be prompted once for your MySQL password):
```powershell
& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p f1_analytics --table < sql\04_portfolio_queries.sql
```
Expected: All 8 result tables print cleanly with zero SQL errors.

---

### Task 4: Build Formatted Excel Data Sheets (`scripts/build_excel_workbook.py`)

**Files:**
- Create: `c:\Users\shash\Desktop\F1\scripts\build_excel_workbook.py`
- Output: `c:\Users\shash\Desktop\F1\excel\F1_Analytics_Dashboard.xlsx`

**Interfaces:**
- Consumes: 5 view CSVs in `data\sql_exports\`
- Produces: Multi-tab Excel workbook with typed Excel Tables (`tbl_RaceResults`, `tbl_DriverSeasons`, `tbl_ConstructorSeasons`, `tbl_PitStops`, `tbl_QualiPace`) and `ODBC_&_Project_Guide`

- [ ] **Step 1: Create `scripts\build_excel_workbook.py`**

Save to `c:\Users\shash\Desktop\F1\scripts\build_excel_workbook.py`:

```python
import csv
from pathlib import Path
import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo

ROOT_DIR = Path(r"c:\Users\shash\Desktop\F1")
EXPORT_DIR = ROOT_DIR / "data" / "sql_exports"
OUT_XLSX = ROOT_DIR / "excel" / "F1_Analytics_Dashboard.xlsx"


def cast_cell(val: str):
    if val == "":
        return None
    try:
        if "." in val:
            return float(val)
        return int(val)
    except ValueError:
        return val


def write_table_sheet(wb: openpyxl.Workbook, sheet_name: str, csv_name: str, table_name: str, start_row: int = 1) -> openpyxl.worksheet.worksheet.Worksheet:
    ws = wb[sheet_name] if sheet_name in wb.sheetnames else wb.create_sheet(title=sheet_name)
    csv_path = EXPORT_DIR / csv_name
    with csv_path.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f))

    headers = rows[0]
    for col_idx, h in enumerate(headers, start=1):
        cell = ws.cell(row=start_row, column=col_idx, value=h)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill("solid", fgColor="1F2937")
        cell.alignment = Alignment(horizontal="center")

    for r_offset, row in enumerate(rows[1:], start=1):
        r_num = start_row + r_offset
        for c_idx, val in enumerate(row, start=1):
            ws.cell(row=r_num, column=c_idx, value=cast_cell(val))

    end_row = start_row + len(rows) - 1
    end_col_letter = get_column_letter(len(headers))
    ref = f"A{start_row}:{end_col_letter}{end_row}"
    tbl = Table(displayName=table_name, ref=ref)
    tbl.tableStyleInfo = TableStyleInfo(name="TableStyleMedium2", showRowStripes=True)
    ws.add_table(tbl)

    for c_idx, h in enumerate(headers, start=1):
        ws.column_dimensions[get_column_letter(c_idx)].width = max(len(h) + 4, 14)

    ws.freeze_panes = f"A{start_row + 1}"
    return ws


def main() -> None:
    wb = openpyxl.Workbook()
    # Create shell sheets for PivotTables & Dashboard in logical order
    ws_dash = wb.active
    ws_dash.title = "Executive_Dashboard"
    ws_dash["A1"] = "Formula 1 (1950–2024) Performance & Strategy Dashboard"
    ws_dash["A1"].font = Font(size=18, bold=True, color="111827")

    for name in ("Pivot_Drivers", "Pivot_Constructors", "Pivot_Circuits_Strategy"):
        wb.create_sheet(title=name)

    write_table_sheet(wb, "Data_Race_Results", "vw_race_results_enriched.csv", "tbl_RaceResults")
    write_table_sheet(wb, "Data_Driver_Seasons", "vw_season_driver_summary.csv", "tbl_DriverSeasons")
    write_table_sheet(wb, "Data_Constructor_Seasons", "vw_season_constructor_summary.csv", "tbl_ConstructorSeasons")
    write_table_sheet(wb, "Data_Pit_Stops", "vw_pit_stop_strategy.csv", "tbl_PitStops")
    write_table_sheet(wb, "Data_Quali_Pace", "vw_qualifying_and_pace_summary.csv", "tbl_QualiPace")

    ws_guide = wb.create_sheet(title="ODBC_&_Project_Guide")
    guide_rows = [
        ("F1 SQL + Excel Data Analysis Project — Reference & ODBC Refresh Guide", ""),
        ("Source Database", "MySQL 8.0 — database: f1_analytics (14 tables, 698,614 rows, 1950–2024)"),
        ("Excel Tables", "tbl_RaceResults, tbl_DriverSeasons, tbl_ConstructorSeasons, tbl_PitStops, tbl_QualiPace"),
        ("Live Refresh Option", "Install MySQL Connector/ODBC 8.0 -> Excel Data -> Get Data -> From Database -> From MySQL Database -> Select vw_* views"),
    ]
    for idx, (k, v) in enumerate(guide_rows, start=1):
        ws_guide.cell(row=idx, column=1, value=k).font = Font(bold=True)
        ws_guide.cell(row=idx, column=2, value=v)
    ws_guide.column_dimensions["A"].width = 28
    ws_guide.column_dimensions["B"].width = 95

    OUT_XLSX.parent.mkdir(parents=True, exist_ok=True)
    wb.save(OUT_XLSX)
    print("Workbook created:", OUT_XLSX)


if __name__ == "__main__":
    main()
```

- [ ] **Step 2: Run `build_excel_workbook.py` and verify the 10-sheet workbook opens cleanly**

Run:
```powershell
python scripts\build_excel_workbook.py
```
Expected: Prints `Workbook created: c:\Users\shash\Desktop\F1\excel\F1_Analytics_Dashboard.xlsx`.

---

### Task 5: Create PivotTables, Slicers, Charts & Executive Dashboard in Excel (Hands-On Excel Steps)

**Files:**
- Modify interactively in Microsoft Excel: `c:\Users\shash\Desktop\F1\excel\F1_Analytics_Dashboard.xlsx`

- [ ] **Step 1: Build Driver PivotTables (`Pivot_Drivers`)**
  1. Go to sheet `Data_Race_Results`, click inside `tbl_RaceResults`.
  2. Click **Insert → PivotTable → Existing Worksheet → `'Pivot_Drivers'!A3`**.
  3. **PivotTable 1 (Top Drivers):**
     - **Rows:** `driver_name`
     - **Values:** `Count of resultId` (rename to `Entries`), `Sum of is_win` (`Wins`), `Sum of is_podium` (`Podiums`), `Sum of is_pole` (`Poles`), `Sum of points` (`Total Points`)
     - Right-click `Sum of is_win` → **Sort → Sort Largest to Smallest**; add a **Value Filter → Top 10** by `Wins` (or keep full list and Top-10 on a chart copy).
  4. Below it (`Pivot_Drivers!A25`), insert a second PivotTable from `tbl_DriverSeasons` (`Data_Driver_Seasons`):
     - **Rows:** `season_year`, `driver_name`
     - **Values:** `Sum of season_points`, `Sum of wins`
     - Filter `computed_season_rank = 1` to show every World Champion (1950–2024).

- [ ] **Step 2: Build Constructor & Reliability PivotTables (`Pivot_Constructors`)**
  1. From `tbl_RaceResults`, insert PivotTable at `'Pivot_Constructors'!A3`:
     - **Rows:** `constructor_name`
     - **Values:** `Count of resultId` (`Entries`), `Sum of is_win` (`Wins`), `Sum of is_podium` (`Podiums`), `Sum of points` (`Points`)
     - Sort descending by `Wins`.
  2. Insert a second PivotTable at `'Pivot_Constructors'!H3` from `tbl_RaceResults`:
     - **Rows:** `decade`
     - **Columns:** `status_category`
     - **Values:** `Count of resultId` → Right-click values → **Show Values As → % of Row Total** (shows exact reliability trend from 1950s to 2020s!).

- [ ] **Step 3: Build Circuit & Pit-Stop Strategy PivotTables (`Pivot_Circuits_Strategy`)**
  1. From `tbl_RaceResults`, insert PivotTable at `'Pivot_Circuits_Strategy'!A3`:
     - **Rows:** `circuit_name`
     - **Values:** `Count of resultId` (`Entries`), `Average of grid_gain` (`Avg Grid Gain`)
  2. From `tbl_PitStops`, insert PivotTable at `'Pivot_Circuits_Strategy'!F3`:
     - **Filters:** `is_red_flag_stop` = `0`
     - **Rows:** `season_year`
     - **Values:** `Average of duration_sec` (`Avg Clean Pit Stop (s)`), `Count of stop_number` (`Total Stops`)
  3. From `tbl_PitStops`, insert PivotTable at `'Pivot_Circuits_Strategy'!K3`:
     - **Filters:** `is_red_flag_stop` = `0`
     - **Rows:** `constructor_name`
     - **Values:** `Average of duration_sec` (sort Smallest to Largest to rank fastest pit crews!).

- [ ] **Step 4: Insert PivotCharts & Slicers and Move to `Executive_Dashboard`**
  1. Click each key PivotTable → **PivotTable Analyze → PivotChart**:
     - Chart 1 (from `Pivot_Drivers` Top 10 Wins): **Clustered Bar Chart** — *"Top 10 Drivers by Career Wins & Podiums"*
     - Chart 2 (from `Pivot_Constructors` Top 10 Wins): **Clustered Column Chart** — *"Top Constructors by Wins & Points"*
     - Chart 3 (from `Pivot_Constructors` Decade × Status): **100% Stacked Column Chart** — *"Reliability Evolution by Decade"*
     - Chart 4 (from `Pivot_Circuits_Strategy` Pit Duration by Year): **Line Chart** — *"Average Clean Pit-Stop Duration (2011–2024)"*
     - Chart 5 (from `Pivot_Circuits_Strategy` Top Circuits): **Bar Chart** — *"Circuit Avg Grid Gain / Activity"*
  2. Move each PivotChart (**Chart Design → Move Chart → Object in: `Executive_Dashboard`**) and arrange into a clean 2×3 grid below row 6.
  3. Click a PivotTable from `tbl_RaceResults` → **PivotTable Analyze → Insert Slicer** → check `f1_era`, `decade`, `season_year`, `constructor_name`, `circuit_country`.
  4. Cut (`Ctrl+X`) and paste (`Ctrl+V`) those Slicers onto the left/top sidebar of `Executive_Dashboard`.
  5. Right-click each Slicer → **Report Connections** → link it to all PivotTables built from `tbl_RaceResults` so clicking one Era or Constructor updates multiple charts together.

- [ ] **Step 5: Add KPI Cards on `Executive_Dashboard` (Rows 3–5)**
  Add clean KPI cards linked directly to the Excel Tables / PivotTables:
  - **Seasons Covered:** `=MAX(tbl_DriverSeasons[season_year])-MIN(tbl_DriverSeasons[season_year])+1` (`75`)
  - **Total Grands Prix:** `=COUNTA(UNIQUE(tbl_RaceResults[raceId]))` on Excel 2021/365 (`1,125`), or reference the `Count of raceId` total from a PivotTable with `raceId` in Rows (in Excel 2019 or earlier)
  - **Total Race Entries:** `=COUNTA(tbl_RaceResults[resultId])` (`25,394`)
  - **Overall Classified Finish Rate:** `=(COUNTIFS(tbl_RaceResults[status_category],"Finished")+COUNTIFS(tbl_RaceResults[status_category],"Lapped"))/COUNTA(tbl_RaceResults[resultId])` *(format as `0.0%`)*
  - **Avg Clean Pit Stop (2011–2024):** `=AVERAGEIF(tbl_PitStops[is_red_flag_stop],0,tbl_PitStops[duration_sec])` *(format as `0.00" s"`)*
  Turn off gridlines (**View → uncheck Gridlines**), add subtle card borders/fills, and save `F1_Analytics_Dashboard.xlsx`.

---

### Task 6: Documentation & Portfolio Packaging

**Files:**
- Create: `c:\Users\shash\Desktop\F1\README.md`

- [ ] **Step 1: Create `README.md`**

Save to `c:\Users\shash\Desktop\F1\README.md`:

```markdown
# Formula 1 (1950–2024) SQL + Excel Data Analysis Project

End-to-end analytics pipeline transforming 14 normalized Formula 1 datasets (698,614 rows across 75 seasons and 1,125 Grands Prix) into a relational MySQL 8.0 database and an interactive Excel BI dashboard.

## Workflow
1. **Clean & Filter (`scripts/clean_data.py`):** Excludes 2025–2026 records (and empty `practice_sessions.csv`), fixes `"+-8:13.256"`, adds `is_shared_drive` and `duration_sec`/`is_red_flag_stop`, and outputs 14 validated CSVs to `data/cleaned/`.
2. **MySQL Warehouse (`sql/01_schema.sql`, `scripts/load_mysql.py`):** Loads 14 InnoDB tables with Primary/Foreign Keys and builds 5 Pivot-ready analytical views (`sql/03_analytics_views.sql`).
3. **Analytical SQL (`sql/04_portfolio_queries.sql`):** Window-function and CTE queries covering driver win efficiency, era dominance, decade reliability, overtaking gains, teammate battles, and pit-stop speeds.
4. **Excel BI Dashboard (`scripts/build_excel_workbook.py`, `excel/F1_Analytics_Dashboard.xlsx`):** 10-tab workbook with Excel Tables, PivotTables, Slicers, PivotCharts, and an Executive Dashboard.
```

- [ ] **Step 2: Verify end-to-end reproducibility**
  - Verify `data\cleaned\` has 14 files matching exact row counts (`cleaning_summary.json`).
  - Verify `f1_analytics` MySQL database has all 14 tables (`SELECT COUNT(*)` checks) and 5 views.
  - Verify `excel\F1_Analytics_Dashboard.xlsx` opens with 0 `#REF!`, `#NAME?`, `#VALUE!`, or `#DIV/0!` errors and responsive Slicers.
