# Key Analytical Insights — Formula 1 Performance & Strategy (1950–2024)

**Scope:** 75 FIA Formula 1 World Championship seasons (`1950–2024`, `raceId <= 1125`) • **698,614 rows** across 14 relational tables • Verified directly against [step2_load_and_clean.sql](../sql/step2_load_and_clean.sql), [step3_views.sql](../sql/step3_views.sql), and [step3_portfolio_queries.sql](../sql/step3_portfolio_queries.sql).

---

## Executive KPI Snapshot (1950–2024)

| Metric | Verified Value | Analytical Source |
| --- | ---: | --- |
| **Seasons Covered** | **75** (`1950–2024`) | `seasons` / `vw_season_driver_summary` (`3,085` rows) |
| **Total Grands Prix** | **1,125** | `races` / `vw_race_results_enriched` |
| **Total Race Entries** | **25,394** *(incl. `172` shared-drive rows across `83` pairs)* | `vw_race_results_enriched` |
| **Drivers / Constructors / Circuits** | **814** / **203** / **77** | Cleaned dimension tables (`1950–2024`) |
| **Classified Finish Rate** | **59.70%** *(`15,161 / 25,394` Finished + Lapped)* | `vw_race_results_enriched` |
| **Clean Pit Stops (`2011–2024`)** | **10,890** *(`481` red-flag stops `> 120s` excluded; `11,371` total)* | `vw_pit_stop_strategy` |
| **Avg Clean Pit-Lane Transit Time** | **24.627 s** *(`24.63 s` headline KPI)* | `vw_pit_stop_strategy` (`is_red_flag_stop = 0`) |
| **Qualifying & Pace Records (`1994–2024`)** | **10,494** rows *(aggregating `589,097` timed laps)* | `vw_qualifying_and_pace_summary` |

> **Headline Takeaway:** Across 75 years, Formula 1 evolved from a **50.28% classified finish rate** in the 1950s (and a **43.84%** reliability trough in the 1980s) to **85.51%** in the 2020s—driven by a **75.82% relative drop in mechanical DNFs**. Meanwhile, constructor parity shifted sharply toward multi-year technical dynasties (`Mercedes` at **69.38%** of Turbo-Hybrid wins; `Red Bull` at **69.12%** of Ground-Effect wins), pit crews converged around sub-24s pit-lane transit leaders (`McLaren` leading 2024 at **23.921 s**), and the **2021** championship delivered **5 official lead changes** and a dead-even **369.5–369.5** tie entering the Abu Dhabi finale.

---

## Q1: All-Time Driver Dominance & Win Efficiency (`min. 50 race entries`)

Volume records belong to the modern calendar expansion (`20–24` races/year), while percentage efficiency highlights early-era icons alongside **Max Verstappen**'s peak modern strike rate.

- **All-Time Volume Benchmark:** **Lewis Hamilton** leads Formula 1 history in wins (**105**), podiums (**202**), and poles (**104**) across **356** race entries (**29.49%** win rate, **56.74%** podium rate), followed by **Michael Schumacher** (**91** wins, **29.55%**) — both tied with **7** World Championships.
- **Highest Modern Strike Rate:** **Max Verstappen** owns the highest win percentage among modern drivers with 50+ entries at **30.14%** (**63** wins, **112** podiums in **209** entries, plus **4** straight titles `2021–2024`), edging both Hamilton (`29.49%`) and Schumacher (`29.55%`).
- **Classic Efficiency Leaders:** Among drivers meeting the 50-entry minimum, **Juan Fangio** (**41.38%** win rate, **60.34%** podium rate, **5** titles in **58** entries) and **Jim Clark** (**34.25%** win rate, **34** poles in **73** entries) set the all-time efficiency ceiling.
- **Longevity Benchmark:** **Fernando Alonso** leads total race entries in the Top 15 with **404** (**32** wins, **106** podiums, **7.92%** win rate).

| Rank | Driver | Nationality | Entries | Wins | Podiums | Poles | Win % | Podium % |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | **Lewis Hamilton** | British | 356 | 105 | 202 | 104 | 29.49% | 56.74% |
| 2 | **Michael Schumacher** | German | 308 | 91 | 155 | 68 | 29.55% | 50.32% |
| 3 | **Max Verstappen** | Dutch | 209 | 63 | 112 | 40 | 30.14% | 53.59% |
| 4 | **Sebastian Vettel** | German | 300 | 53 | 122 | 57 | 17.67% | 40.67% |
| 5 | **Alain Prost** | French | 202 | 51 | 106 | 33 | 25.25% | 52.48% |
| 6 | **Ayrton Senna** | Brazilian | 161 | 41 | 80 | 65 | 25.47% | 49.69% |
| 7 | **Fernando Alonso** | Spanish | 404 | 32 | 106 | 22 | 7.92% | 26.24% |
| 8 | **Nigel Mansell** | British | 190 | 31 | 59 | 32 | 16.32% | 31.05% |
| 9 | **Jackie Stewart** | British | 100 | 27 | 43 | 17 | 27.00% | 43.00% |
| 10 | **Jim Clark** | British | 73 | 25 | 32 | 34 | 34.25% | 43.84% |
| 11 | **Niki Lauda** | Austrian | 173 | 25 | 54 | 24 | 14.45% | 31.21% |
| 12 | **Juan Fangio** | Argentine | 58 | 24 | 35 | 29 | 41.38% | 60.34% |
| 13 | **Nelson Piquet** | Brazilian | 205 | 23 | 60 | 24 | 11.22% | 29.27% |
| 14 | **Nico Rosberg** | German | 206 | 23 | 57 | 30 | 11.17% | 27.67% |
| 15 | **Damon Hill** | British | 116 | 22 | 42 | 20 | 18.97% | 36.21% |

---

## Q2: Top 3 Constructors per F1 Era (`CTEs + DENSE_RANK`)

Analyzing constructor win shares across six technical eras exposes a clear long-term trend toward **winner-take-most concentration** under stable regulatory cycles.

- **All-Time Constructor Leaders (`1950–2024`):** **Ferrari** (**249** wins, **841** podiums) is the only team to rank Top 3 in **all 6 F1 eras**, ahead of **McLaren** (**185** wins, **508** podiums, Top 3 in 4 eras), **Mercedes** (**129** wins, **298** podiums), **Red Bull** (**122** wins, **282** podiums, Top 3 in 3 eras), and **Williams** (**114** wins, **314** podiums).
- **Peak Single-Constructor Concentration:** **Mercedes** captured **69.38%** of all wins (`111 / 160`) in the `2014–2021 Turbo-Hybrid` era (where the Top 3 won **97.50%**, `156 / 160` races), closely matched by **Red Bull** at **69.12%** (`47 / 68`) in `2022–2024 Ground-Effect` (Top 3: **92.65%**, `63 / 68`).
- **Historical Contrast:** In `1950–1969 Classic` (`184` races, `187` driver-win rows due to `5` shared-drive winning entries), **Ferrari** led with just **22.99%** (`43` wins); by `1990–2008 V10/V8`, the Big Three (`Ferrari`, `McLaren`, `Williams`) combined for **83.07%** (`265 / 319`) of victories. *(Note: Ergast separates chassis-engine badges in early eras, e.g., `Lotus-Climax` vs. `Team Lotus`.)*

| F1 Era | Rank | Constructor | Wins | Era Total Wins | Total Points | Era Win Share |
| --- | ---: | --- | ---: | ---: | ---: | ---: |
| **1950-1969 Classic** | 1 | **Ferrari** | 43 | 187 | 1,158.27 | 22.99% |
| **1950-1969 Classic** | 2 | **Lotus-Climax** | 22 | 187 | 281.00 | 11.76% |
| **1950-1969 Classic** | 3 | **BRM** | 13 | 187 | 433.50 | 6.95% |
| **1970-1989 Turbo/Aero** | 1 | **McLaren** | 76 | 300 | 1,370.50 | 25.33% |
| **1970-1989 Turbo/Aero** | 2 | **Ferrari** | 55 | 300 | 1,310.00 | 18.33% |
| **1970-1989 Turbo/Aero** | 3 | **Team Lotus** | 43 | 300 | 904.00 | 14.33% |
| **1990-2008 V10/V8** | 1 | **Ferrari** | 112 | 319 | 2,458.50 | 35.11% |
| **1990-2008 V10/V8** | 2 | **McLaren** | 82 | 319 | 2,108.00 | 25.71% |
| **1990-2008 V10/V8** | 3 | **Williams** | 71 | 319 | 1,697.00 | 22.26% |
| **2009-2013 KERS** | 1 | **Red Bull** | 47 | 94 | 2,357.50 | 50.00% |
| **2009-2013 KERS** | 2 | **McLaren** | 20 | 94 | 1,522.00 | 21.28% |
| **2009-2013 KERS** | 3 | **Ferrari** | 12 | 94 | 1,595.00 | 12.77% |
| **2014-2021 Turbo-Hybrid** | 1 | **Mercedes** | 111 | 160 | 5,408.50 | 69.38% |
| **2014-2021 Turbo-Hybrid** | 2 | **Red Bull** | 28 | 160 | 3,161.50 | 17.50% |
| **2014-2021 Turbo-Hybrid** | 3 | **Ferrari** | 17 | 160 | 3,092.50 | 10.63% |
| **2022-2024 Ground-Effect** | 1 | **Red Bull** | 47 | 68 | 2,051.00 | 69.12% |
| **2022-2024 Ground-Effect** | 2 | **Ferrari** | 10 | 68 | 1,477.00 | 14.71% |
| **2022-2024 Ground-Effect** | 3 | **McLaren** | 6 | 68 | 1,025.00 | 8.82% |

---

## Q3: 75-Year Reliability Transformation (`1950s–2020s`)

Engineering telemetry, power-unit allocation rules, and standard ECUs transformed Formula 1 from an endurance gamble into ultra-reliable sprint precision.

- **The 1950s → 2020s Leap:** Classified finishes jumped **+35.23 percentage points** (**70.07%** relative gain), rising from **50.28%** in the 1950s to **85.51%** in the 2020s (`107` races, `2,139` entries). Over the same span, mechanical/technical DNFs plummeted **-29.60 percentage points** (**39.04% → 9.44%**, a **75.82%** relative reduction).
- **1980s Fragility Trough:** Reliability actually worsened during the first turbocharging boom—the **1980s** recorded the lowest classified finish rate (**43.84%**) and highest mechanical DNF rate (**39.77%**) of any decade. From that 1980s low to the 2020s, classified finishes climbed **+41.67 pp** (**95.05%** relative gain) while mechanical failures fell **76.26%**.
- **Incident Reduction:** Accident/incident DNFs peaked at **17.36%** in the 1990s before dropping to **4.25%** in the 2020s alongside improved circuit run-off, chassis safety, and driver discipline.

| Decade | Races | Total Entries | Classified % *(Finished + Lapped)* | Mechanical / Technical DNF % | Accident / Incident DNF % | DSQ / Withdrawn / DNS % |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **1950s** | 84 | 1,957 | 50.28% | 39.04% | 8.48% | 2.20% |
| **1960s** | 100 | 2,038 | 47.01% | 38.03% | 6.33% | 8.64% |
| **1970s** | 144 | 3,476 | 51.24% | 32.34% | 12.37% | 4.06% |
| **1980s** | 156 | 3,958 | 43.84% | 39.77% | 12.83% | 3.56% |
| **1990s** | 162 | 3,894 | 50.15% | 30.84% | 17.36% | 1.64% |
| **2000s** | 174 | 3,639 | 67.88% | 19.46% | 11.38% | 1.29% |
| **2010s** | 198 | 4,293 | 80.39% | 11.90% | 7.24% | 0.47% |
| **2020s** | 107 | 2,139 | 85.51% | 9.44% | 4.25% | 0.79% |

---

## Q4: Top "Sunday Chargers" (`min. 50 classified starts, grid > 0`)

- **All-Time Leader:** **Marc Surer** (`1980–1986`) tops all drivers with **+8.29** net positions gained per classified finish (`51` starts, rising from an average grid of **17.25** to **8.96**), followed by **Jochen Mass** (**+6.83** across `64` starts) and **Pierluigi Martini** (**+6.40** across `55` starts).
- **Crucial Structural Insight (Era & Ceiling Effect):** Every single driver in the Q4 Top 15 raced predominantly between **1973 and 2002** (`avg_grid` between **10.39** and **17.25**). In those high-attrition eras (`~31%–50%` non-finishes), reliable midfield finishers inherited massive net positions whenever front-runners retired. Conversely, elite qualifiers like Hamilton or Verstappen start near P1–P4 and face a structural ceiling on positive `grid_gain`.

| Rank | Driver | Career Span | Classified Starts | Avg Grid | Avg Finish | Avg Positions Gained |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 1 | **Marc Surer** | 1980–1986 | 51 | 17.25 | 8.96 | +8.29 |
| 2 | **Jochen Mass** | 1973–1982 | 64 | 14.55 | 7.72 | +6.83 |
| 3 | **Pierluigi Martini** | 1985–1995 | 55 | 15.71 | 9.31 | +6.40 |
| 4 | **Jean-Pierre Jarier** | 1973–1983 | 63 | 15.49 | 9.13 | +6.37 |
| 5 | **Mika Salo** | 1994–2002 | 64 | 14.50 | 8.67 | +5.83 |
| 6 | **John Watson** | 1974–1985 | 90 | 12.40 | 6.60 | +5.80 |
| 7 | **Andrea de Cesaris** | 1981–1994 | 71 | 14.04 | 8.34 | +5.70 |
| 8 | **Eddie Cheever** | 1980–1989 | 55 | 13.13 | 7.55 | +5.58 |
| 9 | **Martin Brundle** | 1985–1996 | 83 | 12.76 | 7.19 | +5.57 |
| 10 | **Johnny Herbert** | 1989–2000 | 90 | 13.16 | 7.72 | +5.43 |
| 11 | **Michele Alboreto** | 1981–1994 | 102 | 12.45 | 7.51 | +4.94 |
| 12 | **Thierry Boutsen** | 1983–1993 | 97 | 12.27 | 7.41 | +4.86 |
| 13 | **Emerson Fittipaldi** | 1970–1980 | 94 | 10.67 | 6.02 | +4.65 |
| 14 | **Jo Bonnier** | 1956–1971 | 50 | 11.84 | 7.32 | +4.52 |
| 15 | **Jacques Laffite** | 1974–1986 | 94 | 10.39 | 5.89 | +4.50 |

---

## Q5: Teammate Qualifying & Points Battles (`2021–2024`, from `2014–2024` query)

*Methodology note:* Q5 (`vw_qualifying_and_pace_summary`, `quali_position IS NOT NULL`, `HAVING COUNT(*) >= 10`) aggregates **Grand Prix `race_points`** (sprint points are excluded from `season_points`). Across `2021–2024`, zero points-scoring entries lacked a qualifying record, so `season_points` captures 100% of GP scoring.

- **Red Bull's Widening Chasm:** **Max Verstappen** outscored **Sergio Pérez** in all four seasons (`2021–2024`) while his Saturday qualifying advantage doubled from **3.59** places in 2021 (`2.82` vs. `6.41`) to **6.33** places in 2024 (`2.92` vs. `9.25`), delivering **399.0** GP points to Pérez's **138.0** in 2024.
- **Mercedes' Generational Shift:** After **Lewis Hamilton** comfortably outscored **Valtteri Bottas** in 2021 (**385.5** vs. **219.0**; `2.14` vs. `3.77` avg quali), **George Russell** beat Hamilton on GP points in **2 of their 3 seasons together**—in **2022** (**262.0** vs. **233.0**, despite virtually deadlocked qualifying `6.45` vs. `6.41`) and **2024** (**226.0** vs. **207.0**; `5.17` vs. `8.50`), with Hamilton prevailing in **2023** (**217.0** vs. **157.0**; `6.36` vs. `6.50`).
- **McLaren's Step-Up & Ferrari's Parity:** **Lando Norris** led **Oscar Piastri** in both seasons together, narrowing from a `102`-point gap in 2023 (**184.0** vs. **82.0**) to `79` GP points in 2024 (**344.0** vs. **265.0**; `3.54` vs. `5.42` avg quali) as McLaren claimed the Constructors' fight. At Ferrari, **Charles Leclerc** trailed **Carlos Sainz** by `4.5` GP points in 2021 (**159.0** vs. **163.5**) despite qualifying `1.50` places higher (`6.64` vs. `8.14`), before beating Sainz across `2022–2024` (**291 vs. 228**, **185 vs. 178**, and **327 vs. 262**).
- **Notable Qualifying-vs-Points Inversions:**
  - **2022 Alpine:** **Esteban Ocon** outscored **Fernando Alonso** (**89.0** vs. **81.0**) despite Alonso averaging **2.41** positions higher on Saturday (**8.27** vs. **10.68**).
  - **2023 Alpine:** In GP-only points, **Ocon** edged **Pierre Gasly** (**56.0** vs. **54.0**; quali `11.18` vs. `11.05`), though Gasly's **8** sprint points (vs. Ocon's **2**) reversed the official WDC order (`62` vs. `58`).
  - **2024 Sauber:** **Guanyu Zhou** scored Sauber's only **4.0** GP points while **Valtteri Bottas** posted **0.0** despite Bottas outqualifying him by **2.87** places (**15.13** vs. **18.00**).

### Teammate Battles (`2021–2024` — Full 2024 Grid & Key 2021–2023 Duels)

| Year | Constructor | #1 GP Points Driver | GP Pts *(Sprint)* | Avg Quali | #2 GP Points Driver | GP Pts *(Sprint)* | Avg Quali |
| --- | --- | --- | ---: | ---: | --- | ---: | ---: |
| **2024** | **Red Bull** | Max Verstappen | **399.0** *(+38)* | 2.92 | Sergio Pérez | **138.0** *(+14)* | 9.25 |
| **2024** | **McLaren** | Lando Norris | **344.0** *(+30)* | 3.54 | Oscar Piastri | **265.0** *(+27)* | 5.42 |
| **2024** | **Ferrari** | Charles Leclerc | **327.0** *(+29)* | 5.33 | Carlos Sainz *(23 Q)* | **262.0** *(+28)* | 5.52 |
| **2024** | **Mercedes** | George Russell | **226.0** *(+19)* | 5.17 | Lewis Hamilton | **207.0** *(+16)* | 8.50 |
| **2024** | **Aston Martin** | Fernando Alonso | **70.0** *(+0)* | 9.58 | Lance Stroll | **24.0** *(+0)* | 12.83 |
| **2024** | **Alpine F1 Team** | Pierre Gasly | **40.0** *(+2)* | 13.21 | Esteban Ocon *(23 Q)* | **23.0** *(+0)* | 14.39 |
| **2024** | **Haas F1 Team** | Nico Hülkenberg | **36.0** *(+5)* | 11.79 | Kevin Magnussen *(22 Q)* | **14.0** *(+2)* | 14.27 |
| **2024** | **RB F1 Team** | Yuki Tsunoda | **29.0** *(+1)* | 11.13 | Daniel Ricciardo *(18 Q)* | **7.0** *(+5)* | 13.17 |
| **2024** | **Williams** | Alexander Albon | **12.0** *(+0)* | 12.58 | Logan Sargeant *(14 Q)* | **0.0** *(+0)* | 17.50 |
| **2024** | **Sauber** | Guanyu Zhou | **4.0** *(+0)* | 18.00 | Valtteri Bottas | **0.0** *(+0)* | 15.13 |
| **2023** | **Red Bull** | Max Verstappen | **530.0** *(+45)* | 3.00 | Sergio Pérez | **260.0** *(+25)* | 9.05 |
| **2023** | **Mercedes** | Lewis Hamilton | **217.0** *(+17)* | 6.36 | George Russell | **157.0** *(+18)* | 6.50 |
| **2023** | **Aston Martin** | Fernando Alonso | **198.0** *(+8)* | 7.00 | Lance Stroll | **68.0** *(+6)* | 12.45 |
| **2023** | **Ferrari** | Charles Leclerc | **185.0** *(+21)* | 4.45 | Carlos Sainz | **178.0** *(+22)* | 5.36 |
| **2023** | **McLaren** | Lando Norris | **184.0** *(+21)* | 8.14 | Oscar Piastri | **82.0** *(+15)* | 9.86 |
| **2023** | **Alpine F1 Team** | Esteban Ocon | **56.0** *(+2)* | 11.18 | Pierre Gasly | **54.0** *(+8)* | 11.05 |
| **2022** | **Red Bull** | Max Verstappen | **433.0** *(+21)* | 2.59 | Sergio Pérez | **291.0** *(+14)* | 5.00 |
| **2022** | **Ferrari** | Charles Leclerc | **291.0** *(+17)* | 3.00 | Carlos Sainz | **228.0** *(+18)* | 3.82 |
| **2022** | **Mercedes** | George Russell | **262.0** *(+13)* | 6.45 | Lewis Hamilton | **233.0** *(+7)* | 6.41 |
| **2022** | **McLaren** | Lando Norris | **116.0** *(+6)* | 8.05 | Daniel Ricciardo | **34.0** *(+3)* | 12.14 |
| **2022** | **Alpine F1 Team** | Esteban Ocon | **89.0** *(+3)* | 10.68 | Fernando Alonso | **81.0** *(+0)* | 8.27 |
| **2021** | **Red Bull** | Max Verstappen | **388.5** *(+7)* | 2.82 | Sergio Pérez | **190.0** *(+0)* | 6.41 |
| **2021** | **Mercedes** | Lewis Hamilton | **385.5** *(+2)* | 2.14 | Valtteri Bottas | **219.0** *(+7)* | 3.77 |
| **2021** | **Ferrari** | Carlos Sainz | **163.5** *(+1)* | 8.14 | Charles Leclerc | **159.0** *(+0)* | 6.64 |
| **2021** | **McLaren** | Lando Norris | **160.0** *(+0)* | 6.59 | Daniel Ricciardo | **114.0** *(+1)* | 9.64 |
| **2021** | **Alpine F1 Team** | Fernando Alonso | **81.0** *(+0)* | 11.00 | Esteban Ocon | **74.0** *(+0)* | 11.00 |

---

## Q6: Fastest Pit-Stop Crews by Season (`2011–2024`, clean stops only)

*Metric definition:* Ergast `pit_stops` measures **total pit-lane transit time** (pit entry to pit exit), not stationary jack time. Filtering `is_red_flag_stop = 0` (`duration <= 120s`) retains **10,890** clean stops (overall mean **24.627 s**).

- **Red Bull Dynasty (`7` #1 Seasons):** **Red Bull** led the grid in pit-lane efficiency for **7 of 14 seasons** (`2011–2013` and `2019–2022`), followed by **Mercedes** (`4`: `2014–2016`, `2018`), **Ferrari** (`2`: `2017`, `2023`), and **McLaren** (`1`: `2024`).
- **2024 Shift to McLaren:** In 2024, **McLaren** took #1 for the first time (**23.921 s** avg across `77` clean stops), beating **Alpine F1 Team** (**24.221 s**, `71` stops; season-fastest single transit **15.790 s**) and **Mercedes** (**24.250 s**, `78` stops), while defending pit-stop powerhouse **Red Bull** slipped to 5th (**24.357 s**, `80` stops).
- **Regulation & Pit-Lane Speed Impact:** Pit-lane averages were fastest in the `2009–2013 KERS` sample (`2011–2013`, **23.574 s** avg; peak **23.284 s** in `2012`), rose to **25.075 s** in `2014–2021 Turbo-Hybrid` (after stricter 80 km/h pit-lane speed limits and heavier 2017 wider tyres), and tightened slightly to **24.919 s** in `2022–2024 Ground-Effect`. The fastest individual clean pit-lane transit in the dataset is **12.897 s** (Pastor Maldonado, Williams, `2011 Abu Dhabi GP`), reflecting Abu Dhabi's short pit-lane geometry.

| Season | Fastest Pit Crew (#1) | Clean Stops | #1 Avg Pit (s) | #2 Constructor (Avg) | #3 Constructor (Avg) | Grid Yearly Avg (s) |
| --- | --- | ---: | ---: | --- | --- | ---: |
| **2024** | **McLaren** | 77 | 23.921 | Alpine F1 Team (24.221 s) | Mercedes (24.250 s) | 25.047 |
| **2023** | **Ferrari** | 69 | 23.663 | Red Bull (23.928 s) | Aston Martin (24.129 s) | 25.063 |
| **2022** | **Red Bull** | 83 | 23.952 | Alpine F1 Team (23.999 s) | Aston Martin (24.163 s) | 24.632 |
| **2021** | **Red Bull** | 78 | 23.978 | Ferrari (24.302 s) | McLaren (24.527 s) | 25.440 |
| **2020** | **Red Bull** | 55 | 24.528 | Renault (24.612 s) | AlphaTauri (24.922 s) | 25.363 |
| **2019** | **Red Bull** | 65 | 23.972 | Haas F1 Team (24.472 s) | Williams (24.476 s) | 24.939 |
| **2018** | **Mercedes** | 54 | 23.672 | Red Bull (23.778 s) | Renault (24.207 s) | 24.674 |
| **2017** | **Ferrari** | 64 | 23.073 | Mercedes (23.461 s) | Red Bull (23.603 s) | 24.426 |
| **2016** | **Mercedes** | 77 | 23.750 | McLaren (23.968 s) | Force India (24.001 s) | 25.001 |
| **2015** | **Mercedes** | 75 | 23.811 | Red Bull (24.776 s) | Williams (25.146 s) | 25.500 |
| **2014** | **Mercedes** | 74 | 24.297 | Ferrari (24.355 s) | McLaren (24.455 s) | 25.187 |
| **2013** | **Red Bull** | 89 | 22.523 | Ferrari (22.569 s) | Mercedes (22.642 s) | 23.872 |
| **2012** | **Red Bull** | 85 | 22.147 | Ferrari (22.244 s) | Mercedes (22.462 s) | 23.284 |
| **2011** | **Red Bull** | 104 | 22.427 | McLaren (22.582 s) | Mercedes (22.625 s) | 23.568 |

---

## Q7: Circuit Difficulty, DNF Leaders & Overtaking Profile (`min. 15 races hosted`)

Among the **27 circuits** hosting at least 15 championship races, attrition and pole conversion split sharply between historic high-attrition venues and modern Tilke-era circuits.

- **Highest DNF Leaders:** **Watkins Glen** (**51.92%** DNF across `20` races, `1961–1980`) and **Kyalami** (**50.92%** across `20` races, `1967–1993`) are the only qualified venues above 50% attrition, followed by **Autódromo Juan y Oscar Gálvez** (**49.77%**), **Indianapolis Motor Speedway** (**49.39%**), **Imola / Autodromo Enzo e Dino Ferrari** (**49.17%**, `31` races), and **Circuit de Monaco** (**48.50%** across `70` races `1950–2024`).
- **Lowest DNF Circuits:** **Yas Marina Circuit** (**14.88%**, `16` races `2009–2024`), **Shanghai International Circuit** (**16.57%**, `17` races `2004–2024`), and **Bahrain International Circuit** (**19.09%**, `21` races `2004–2024`) sit below 20% attrition.
- **Pole Dominance vs. Overtaking:** **Circuit de Barcelona-Catalunya** exhibits the highest pole-to-win conversion (**70.59%** across `34` races, `avg_grid_gain = +1.90`), followed by **Yas Marina** (**68.75%**, `+1.07`) and **Marina Bay Singapore** (**66.67%**, `+1.63`). By contrast, **Autodromo Nazionale di Monza** (`74` races) converts pole to win only **32.89%** of the time (`43.05%` DNF, `+3.45` avg grid gain) due to slipstream dynamics, while **Kyalami** (**20.00%**) and **Indianapolis** (**26.32%**, highest `avg_grid_gain = +5.09`) produced frequent upsets.
- **Era Confounding Caveat:** High-DNF leaders largely reflect **when** they hosted races (`1950s–1990s`, when mechanical failure rates were `30%–40%`), whereas `2004+` circuits benefit from modern `80%–85%+` reliability—explaining why modern venues simultaneously show low `dnf_rate_pct` and low `avg_grid_gain`.

### Selected Venues from the 27 Qualified Circuits (`min. 15 races hosted`)

| Circuit | Country | Era Span | Races | DNF Rate % | Avg Grid Gain | Pole-to-Win % |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| **Watkins Glen** | USA | 1961–1980 | 20 | 51.92% | +4.41 | 45.45% |
| **Kyalami** | South Africa | 1967–1993 | 20 | 50.92% | +4.81 | 20.00% |
| **Autódromo Juan y Oscar Gálvez** | Argentina | 1953–1998 | 20 | 49.77% | +3.83 | 31.82% |
| **Indianapolis Motor Speedway** | USA | 1950–2007 | 19 | 49.39% | +5.09 | 26.32% |
| **Autodromo Enzo e Dino Ferrari** | Italy | 1980–2024 | 31 | 49.17% | +3.48 | 35.48% |
| **Circuit de Monaco** | Monaco | 1950–2024 | 70 | 48.50% | +3.33 | 45.07% |
| **Autodromo Nazionale di Monza** | Italy | 1950–2024 | 74 | 43.05% | +3.45 | 32.89% |
| **Circuit de Spa-Francorchamps** | Belgium | 1950–2024 | 57 | 39.19% | +3.02 | 36.84% |
| **Silverstone Circuit** | UK | 1950–2024 | 59 | 38.10% | +3.01 | 37.29% |
| **Circuit de Barcelona-Catalunya** | Spain | 1991–2024 | 34 | 29.74% | +1.90 | **70.59%** |
| **Marina Bay Street Circuit** | Singapore | 2008–2024 | 15 | 23.58% | +1.63 | 66.67% |
| **Bahrain International Circuit** | Bahrain | 2004–2024 | 21 | 19.09% | +1.07 | 47.62% |
| **Shanghai International Circuit** | China | 2004–2024 | 17 | 16.57% | +1.14 | 58.82% |
| **Yas Marina Circuit** | UAE | 2009–2024 | 16 | **14.88%** | +1.07 | 68.75% |

---

## Q8: The 2021 Championship Battle (Round-by-Round Trajectory)

The **2021** title fight between **Max Verstappen** and **Lewis Hamilton** produced **5 official championship lead changes** across **22 rounds**, culminating in a historic tie entering the final race.

1. **Opening Surge (R1–R4):** Hamilton led from Bahrain (`25.0–18.0`) through Spain, peaking at **+14 points** (`94.0–80.0`) after winning 3 of the first 4 Grands Prix.
2. **Mid-Season Red Bull Breakaway (R5–R10):** Verstappen seized P1 in Monaco (`105.0–101.0`, Lead Change #1) and rattled off wins in France, Styria, and Austria to build the season's largest points gap of **+32 points** (`182.0–150.0`) at Round 9.
3. **Summer Swing & Half-Points Spa (R11–R15):** Hamilton reclaimed P1 after Silverstone/Hungary (`195.0–187.0`, Lead Change #2) and held a `+3`-point edge after half-points Belgium (`202.5–199.5`). Verstappen retook the lead at Zandvoort (Lead Change #3, `224.5–221.5`), Hamilton nudged back ahead by **+2** at Sochi (Lead Change #4, `246.5–244.5`), and Verstappen immediately swung it back in Turkey (Lead Change #5, `262.5–256.5`).
4. **Dead-Heat Climax (R19–R22):** Hamilton won three straight races (`São Paulo`, `Qatar`, `Saudi Arabia`) to erase a `19`-point deficit after Mexico City (`312.5–293.5`), tying Verstappen at **369.5–369.5** leaving Round 21 (Verstappen remained P1 on win countback: **9** vs. **8**). Verstappen won Round 22 in Abu Dhabi to seal his maiden title **395.5 to 387.5** (**10** wins to **8**).

| Round | Grand Prix | Leader (`P1`) | Verstappen Pts (Wins) | Hamilton Pts (Wins) | Gap *(VER − HAM)* |
| ---: | --- | --- | ---: | ---: | ---: |
| 1 | Bahrain Grand Prix | Lewis Hamilton | 18.0 (0) | 25.0 (1) | -7.0 |
| 2 | Emilia Romagna Grand Prix | Lewis Hamilton | 43.0 (1) | 44.0 (1) | -1.0 |
| 3 | Portuguese Grand Prix | Lewis Hamilton | 61.0 (1) | 69.0 (2) | -8.0 |
| 4 | Spanish Grand Prix | Lewis Hamilton | 80.0 (1) | 94.0 (3) | **-14.0** |
| 5 | Monaco Grand Prix *(Lead Change #1)* | **Max Verstappen** | 105.0 (2) | 101.0 (3) | +4.0 |
| 6 | Azerbaijan Grand Prix | Max Verstappen | 105.0 (2) | 101.0 (3) | +4.0 |
| 7 | French Grand Prix | Max Verstappen | 131.0 (3) | 119.0 (3) | +12.0 |
| 8 | Styrian Grand Prix | Max Verstappen | 156.0 (4) | 138.0 (3) | +18.0 |
| 9 | Austrian Grand Prix | Max Verstappen | 182.0 (5) | 150.0 (3) | **+32.0** |
| 10 | British Grand Prix | Max Verstappen | 185.0 (5) | 177.0 (4) | +8.0 |
| 11 | Hungarian Grand Prix *(Lead Change #2)* | **Lewis Hamilton** | 187.0 (5) | 195.0 (4) | -8.0 |
| 12 | Belgian Grand Prix *(half points)* | Lewis Hamilton | 199.5 (6) | 202.5 (4) | -3.0 |
| 13 | Dutch Grand Prix *(Lead Change #3)* | **Max Verstappen** | 224.5 (7) | 221.5 (4) | +3.0 |
| 14 | Italian Grand Prix | Max Verstappen | 226.5 (7) | 221.5 (4) | +5.0 |
| 15 | Russian Grand Prix *(Lead Change #4)* | **Lewis Hamilton** | 244.5 (7) | 246.5 (5) | -2.0 |
| 16 | Turkish Grand Prix *(Lead Change #5)* | **Max Verstappen** | 262.5 (7) | 256.5 (5) | +6.0 |
| 17 | United States Grand Prix | Max Verstappen | 287.5 (8) | 275.5 (5) | +12.0 |
| 18 | Mexico City Grand Prix | Max Verstappen | 312.5 (9) | 293.5 (5) | +19.0 |
| 19 | São Paulo Grand Prix | Max Verstappen | 332.5 (9) | 318.5 (6) | +14.0 |
| 20 | Qatar Grand Prix | Max Verstappen | 351.5 (9) | 343.5 (7) | +8.0 |
| 21 | Saudi Arabian Grand Prix *(countback tie)* | Max Verstappen | 369.5 (9) | 369.5 (8) | **0.0** |
| 22 | Abu Dhabi Grand Prix *(Title Decider)* | **Max Verstappen** | **395.5 (10)** | **387.5 (8)** | **+8.0** |

---

*Verification note:* All metrics, percentages, counts, and rankings above were programmatically verified against the cleaned `1950–2024` dataset (`races.year <= 2024` / `raceId <= 1125`) using SQLite in-memory SQL views and MySQL `DECIMAL` half-away-from-zero rounding parity checks, with zero discrepancies across Q1–Q8.
