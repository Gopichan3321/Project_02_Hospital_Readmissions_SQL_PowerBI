# Hospital Patient Admissions & Readmissions (SQL + Power BI)

Which diabetic patients are readmitted to hospital within 30 days of discharge, and what can the hospital change?
This project builds a normalized MySQL database from one raw CSV, answers 18 business questions with SQL
(joins, CTEs, window functions), and presents the results in a Power BI report and a PowerPoint deck.

## Business problem
Unplanned readmissions cost hospitals money and signal gaps in care. Hospital managers need to know which patient
groups return most often so that follow-up effort goes where it matters.

## Dataset
- **Name:** Diabetes 130-US Hospitals for Years 1999-2008 (Strack et al., 2014), also available on Kaggle.
- **Size:** 101,766 hospital encounters, 71,518 unique patients, 50 columns.
- **Target:** `readmitted` = `<30` (back within 30 days), `>30`, or `NO`. This project uses `<30` as the 30-day readmission flag.
- **License:** CC BY 4.0. Citation: Strack, DeShazo, Gennings, Olmo, Ventura, Cios, Clore (2014), *Impact of HbA1c Measurement on Hospital Readmission Rates*, BioMed Research International.
- **Files:** `data/raw/diabetic_data.csv` (original file, copied from a public GitHub mirror of the UCI data).

## Tools
MySQL 8 (SQL scripts were tested on MariaDB 10.11, which is MySQL-compatible), Python (pymysql, pandas) for the pipeline runner, Power BI (Power Query, DAX), PowerPoint.

## Project structure
```
Project_02_Hospital_Readmissions_SQL_PowerBI/
|-- README.md
|-- data/
|   |-- raw/diabetic_data.csv
|   `-- powerbi_tables/               # CSV exports of the 2 SQL views (for Power BI)
|-- sql/
|   |-- 01_schema.sql                 # database, tables, lookup data
|   |-- 02_load_and_transform.sql     # LOAD DATA, cleaning, normalization
|   |-- 03_data_quality_checks.sql    # 7 data quality checks
|   |-- 04_analysis_queries.sql       # 18 analysis queries
|   `-- 05_powerbi_views.sql          # reporting views
|-- scripts/
|   `-- run_pipeline.py               # runs all SQL files and exports results
|-- outputs/
|   |-- analysis/                     # result of every analysis query (CSV)
|   `-- data_quality/                 # result of every data quality check (CSV)
|-- docs/erd_data_model.png           # data model diagram
|-- powerbi/
|   |-- Power_BI_Build_Guide.md       # step-by-step report build (3 pages)
|   |-- PowerQuery_M.pq
|   |-- DAX_Measures.dax
|   `-- readmissions_theme.json
`-- presentation/Hospital_Readmissions_Presentation.pptx
```
> The `.pbix` file must be created in Power BI Desktop. Follow `powerbi/Power_BI_Build_Guide.md` and save it as `powerbi/Hospital_Readmissions_Report.pbix`.

## How to run
1. Install MySQL 8 and Python packages: `pip install pymysql pandas`.
2. From the project root: `python scripts/run_pipeline.py --user root --password YOUR_PASSWORD`
   (it runs the 5 SQL files in the right order and writes all results to `outputs/` and `data/powerbi_tables/`).
3. Or run the SQL files yourself in order 01, 02, 05, 03, 04 (use `mysql --local-infile=1` for the CSV load).

## Action (what was done)
1. **Staging:** loaded the raw CSV as text into `stg_diabetic_data` with `LOAD DATA LOCAL INFILE`.
2. **Cleaning:** turned `?` into NULL, removed a hidden Windows carriage return in the last column, cast data types, dropped `weight` (97% missing), treated `None` in lab columns as "not tested".
3. **Modelling:** split the data into `patients`, `encounters`, `encounter_medications` (23 drug columns unpivoted) and three lookup tables, with primary and foreign keys (see `docs/erd_data_model.png`).
4. **Data quality:** 7 checks (row counts, duplicates, missing values, orphan keys, value ranges, conflicting race values, logical inconsistencies).
5. **Analysis:** 18 queries covering KPIs, age, admission type, discharge destination, prior visits, length of stay, diagnosis groups, HbA1c testing, insulin, specialties (rank and Pareto), patient-level concentration, a rule-based risk score, and a race and gender equity view.
6. **Power BI:** two views as flat tables, DAX measures, 3 report pages (see the build guide).
7. **Presentation:** 10-slide deck.

## Data quality findings
| Finding | Handling |
|---|---|
| `weight` missing in 96.9% of rows | Column dropped |
| `medical_specialty` missing in 49.1% | Kept as 'Unknown' and reported separately |
| HbA1c not tested in 83.3%, glucose serum in 94.8% | NULL treated as "not tested" |
| 123 patients have different race values across encounters | One value chosen with `MAX()`; documented |
| 86 expired or hospice encounters are marked as readmitted (they cannot be readmitted) | Flag `readmission_eligible`; rate shown both ways (11.16% all, 11.39% eligible only) |
| No duplicate encounter IDs, no orphan foreign keys, length of stay 1 to 14 days | OK |

## Results
| Finding | Evidence (SQL query) |
|---|---|
| Overall 30-day readmission rate | 11,357 of 101,766 encounters = **11.16%** (Q01) |
| Prior hospital use is the strongest signal | 3+ inpatient visits in the past year: **25.66%** vs none: 8.44% (3.0x). They are 6.9% of encounters but about 16% of readmissions (Q06) |
| Discharge destination | Facility transfer **16.40%** vs home **9.30%** (1.8x) (Q05) |
| Length of stay | 1-3 days: 9.69%, 4-7 days: 12.19%, 8-14 days: 13.37% (Q07) |
| Primary diagnosis | Diabetes 12.98% and injury 12.25% highest; musculoskeletal 9.50% and respiratory 9.73% lowest (Q08) |
| HbA1c testing | Tested **9.85%** vs not tested **11.42%**; only 16.7% of encounters were tested (Q09) |
| Insulin | Dose down 13.90%, dose up 12.99%, steady 11.13%, no insulin 10.04% (Q10) |
| Specialties (at least 500 encounters) | Nephrology 15.38% highest, cardiology 7.94% lowest (Q11) |
| Age | Lowest under 20; peak at 20 to 30 (14.24%, small group); about 11-12% for ages 60+ (Q03) |
| Risk score (rule-based) | Score 3 or more = 21.5% of encounters, **35.4%** of readmissions, rate 18.35%, lift 1.64x (Q15) |
| Race and gender | Rates are close across groups (about 7.5% to 12.2%); groups with few encounters are noisy (Q16) |

## Recommendations
1. **Flag repeat patients:** review every patient with 2+ prior inpatient visits before discharge and call within 7 days.
2. **Strengthen transfer handoffs:** standard handoff checklist for transfers to nursing, rehab and other facilities.
3. **Test HbA1c routinely:** only 16.7% of stays have a test; add it to the admission order set.
4. **Follow up on insulin changes:** dose-down and dose-up patients return most; add pharmacist or nurse follow-up.
5. **Fix data capture:** require medical specialty (missing 49%) and HbA1c at admission.

## Limitations
- Results show association, not cause. For example, sicker patients may be tested less often or have insulin changed more often.
- The data covers 1999 to 2008 and only diabetic inpatient stays of 1 to 14 days, so rates may differ today.
- Q14 (patient-level concentration) is descriptive: a patient who is readmitted also has more encounters by definition, so visit count is not a predictor.
- The risk score is a simple rule, not a trained model.
- The lookup tables (admission type, discharge disposition, admission source) were typed from the UCI `IDS_mapping` documentation; check them against the original `IDS_mapping.csv` before using this for anything critical. The category groupings are my own.
- The SQL was tested on MariaDB 10.11; MySQL 8 should behave the same, but the pipeline was not run on MySQL itself.

## Next steps
Build a trained readmission-risk model (Python + machine learning) on this dataset and compare it with the rule-based score.
