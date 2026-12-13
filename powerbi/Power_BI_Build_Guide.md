# Power BI Build Guide - Hospital Readmissions Report

> A `.pbix` file can only be created inside Power BI Desktop (Windows). Follow this guide (about 60 minutes)
> and save the report as `powerbi/Hospital_Readmissions_Report.pbix`.

## 0. Get the data
Run the SQL pipeline first (`python scripts/run_pipeline.py ...`, see README). It creates two files in `data/powerbi_tables/`
(`vw_encounter_details.csv`, `vw_medications_flat.csv`). They are already included in this project, so you can start directly.

## 1. Load data
**Option A (CSV, easiest):**
1. Get data > Text/CSV > `vw_encounter_details.csv` > Transform Data > Advanced Editor > paste Query 1 from `PowerQuery_M.pq` (update the path) > name it **Encounters**.
2. Repeat for `vw_medications_flat.csv` using the commented Query 2 (remove the `//`) > name it **Medications**.

**Option B (live MySQL):** Get data > MySQL database > server `localhost`, database `hospital_readmissions` > select the two views.

## 2. Model
1. Model view: create a relationship **Medications[encounter_id] -> Encounters[encounter_id]** (many to one, single direction).
2. Data view: **Sort by column** -> `age_group` by `age_sort`.
3. Hide `age_sort`, `encounter_id` and `patient_nbr` from report view (keep them in the model).

## 3. Theme and measures
1. View > Themes > Browse for themes > `readmissions_theme.json`.
2. Create the `_Measures` table and add all measures from `DAX_Measures.dax`.
3. Add the three calculated columns (`Risk Score`, `Risk Band`, `Risk Band Sort`) to **Encounters**; set `Risk Band` to sort by `Risk Band Sort`.
4. Format: rates and shares as **Percentage (1 decimal)**, `Avg Length of Stay` as 1 decimal, `Readmission Lift` and `Prior Use Multiple` as 2 decimals.

## 4. Report pages

### Page 1 - Overview
| Visual | Fields |
|---|---|
| Slicers | age_group, admission_type, gender |
| Cards (5) | Total Encounters, Unique Patients, Readmitted 30d, Readmission Rate, Avg Length of Stay |
| Donut | Legend: readmitted, Values: Total Encounters |
| Column | Axis: age_group, Values: Readmission Rate |
| Bar | Axis: discharge_category, Values: Readmission Rate (sort descending) |
| Bar | Axis: admission_type, Values: Readmission Rate |

### Page 2 - Readmission Drivers
| Visual | Fields |
|---|---|
| Column | Axis: prior_inpatient_bucket, Values: Readmission Rate, tooltip: Readmission Lift |
| Column | Axis: los_band, Values: Readmission Rate |
| Matrix | Rows: a1c_tested, Columns: medication_change, Values: Readmission Rate |
| Column | Axis: insulin_status, Values: Readmission Rate |
| Bar | Axis: primary_diagnosis_group, Values: Readmission Rate |
| Card | `Insight Prior Use` |

### Page 3 - Risk and Medications
| Visual | Fields |
|---|---|
| Cards | Readmission Rate (filter Risk Band = High), Share of Encounters, Share of Readmissions |
| Column | Axis: Risk Band, Values: Readmission Rate |
| Clustered bar | Axis: Risk Band, Values: Share of Encounters and Share of Readmissions |
| Table | medical_specialty, Total Encounters, Readmission Rate, Readmission Lift (background color by `Lift Color`) |
| Table | Medications[drug_name], Drug Prescriptions, Drug Readmission Rate |

## 5. Polish checklist
- Use Edit interactions so slicers affect all visuals.
- Turn on data labels, sort bars by value, and add alt text.
- Add a page navigator (Insert > Buttons > Navigator > Page navigator).
- Take screenshots of each page into `powerbi/screenshots/`.

## 6. Expected values (use to verify your report)
| Check | Expected |
|---|---|
| Total Encounters / Unique Patients | 101,766 / 71,518 |
| Readmitted 30d / Readmission Rate | 11,357 / 11.16% |
| Readmission Rate (Eligible) | 11.39% |
| Avg Length of Stay | 4.40 days |
| 3+ prior inpatient visits vs none | 25.66% vs 8.44% |
| Facility transfer vs home discharge | 16.40% vs 9.30% |
| HbA1c tested vs not tested | 9.85% vs 11.42% (tested share 16.7%) |
| Risk Band: Low / Medium / High | 7.59% / 13.24% / 18.35% |
