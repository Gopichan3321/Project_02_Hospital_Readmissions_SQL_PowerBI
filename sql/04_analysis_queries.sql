-- ============================================================
-- File 04: business analysis queries (run after files 02 and 05)
-- Each query starts with a marker line "-- Qxx: title".
-- Readmission rate = share of encounters readmitted within 30 days.
-- Skills shown: JOIN, GROUP BY, HAVING, CASE, subquery, CTE, window functions
-- ============================================================
USE hospital_readmissions;

-- Q01: Headline KPIs
SELECT COUNT(*)                                   AS total_encounters,
       COUNT(DISTINCT patient_nbr)                AS unique_patients,
       SUM(readmitted_30d)                        AS readmitted_30d,
       ROUND(100 * AVG(readmitted_30d), 2)        AS readmit_rate_pct,
       ROUND(100 * SUM(CASE WHEN readmission_eligible = 1 THEN readmitted_30d END) / SUM(readmission_eligible), 2) AS readmit_rate_eligible_pct,
       ROUND(AVG(time_in_hospital), 2)            AS avg_length_of_stay_days,
       ROUND(AVG(num_medications), 1)             AS avg_medications,
       ROUND(AVG(num_lab_procedures), 1)          AS avg_lab_procedures
FROM vw_encounter_details;

-- Q02: Readmission outcome distribution (window function for the percentage)
SELECT readmitted,
       COUNT(*) AS encounters,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
FROM encounters
GROUP BY readmitted
ORDER BY encounters DESC;

-- Q03: Readmission rate by age group
SELECT age_group, age_sort,
       COUNT(*) AS encounters,
       SUM(readmitted_30d) AS readmitted_30d,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY age_group, age_sort
ORDER BY age_sort;

-- Q04: Readmission rate by admission type (types with at least 100 encounters)
SELECT admission_type,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY admission_type
HAVING COUNT(*) >= 100
ORDER BY readmit_rate_pct DESC;

-- Q05: Readmission rate by discharge category
SELECT discharge_category,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY discharge_category
ORDER BY readmit_rate_pct DESC;

-- Q06: Prior inpatient visits in the last year vs readmission, with lift against the overall rate
SELECT prior_inpatient_bucket,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct,
       ROUND(AVG(readmitted_30d) / (SELECT AVG(readmitted_30d) FROM encounters), 2) AS lift_vs_overall
FROM vw_encounter_details
GROUP BY prior_inpatient_bucket
ORDER BY prior_inpatient_bucket;

-- Q07: Length of stay band vs readmission
SELECT los_band,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY los_band
ORDER BY MIN(time_in_hospital);

-- Q08: Primary diagnosis group vs readmission
SELECT primary_diagnosis_group,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY primary_diagnosis_group
ORDER BY readmit_rate_pct DESC;

-- Q09: HbA1c testing and medication change vs readmission
SELECT a1c_tested, medication_change,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY a1c_tested, medication_change
ORDER BY a1c_tested, medication_change;

-- Q10: Insulin status vs readmission
SELECT insulin_status,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY insulin_status
ORDER BY readmit_rate_pct DESC;

-- Q11: Medical specialties ranked by readmission rate (CTE + RANK, at least 500 encounters)
WITH specialty_stats AS (
    SELECT medical_specialty,
           COUNT(*) AS encounters,
           SUM(readmitted_30d) AS readmitted_30d,
           AVG(readmitted_30d) AS rate
    FROM vw_encounter_details
    WHERE medical_specialty <> 'Unknown'
    GROUP BY medical_specialty
    HAVING COUNT(*) >= 500
)
SELECT RANK() OVER (ORDER BY rate DESC) AS rate_rank,
       medical_specialty, encounters, readmitted_30d,
       ROUND(100 * rate, 2) AS readmit_rate_pct
FROM specialty_stats
ORDER BY rate_rank;

-- Q12: Pareto - which specialties produce most of the readmissions (cumulative share with a window function)
WITH by_specialty AS (
    SELECT medical_specialty, SUM(readmitted_30d) AS readmitted_30d
    FROM vw_encounter_details
    GROUP BY medical_specialty
)
SELECT medical_specialty, readmitted_30d,
       ROUND(100 * readmitted_30d / SUM(readmitted_30d) OVER (), 2) AS pct_of_readmissions,
       ROUND(100 * SUM(readmitted_30d) OVER (ORDER BY readmitted_30d DESC, medical_specialty) / SUM(readmitted_30d) OVER (), 2) AS cumulative_pct
FROM by_specialty
ORDER BY readmitted_30d DESC, medical_specialty
LIMIT 10;

-- Q13: Top 3 specialties by volume inside each admission type (ROW_NUMBER with PARTITION BY)
WITH ranked AS (
    SELECT admission_type, medical_specialty,
           COUNT(*) AS encounters,
           ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct,
           ROW_NUMBER() OVER (PARTITION BY admission_type ORDER BY COUNT(*) DESC) AS rn
    FROM vw_encounter_details
    WHERE admission_type IN ('Emergency', 'Urgent', 'Elective')
    GROUP BY admission_type, medical_specialty
)
SELECT admission_type, rn AS volume_rank, medical_specialty, encounters, readmit_rate_pct
FROM ranked
WHERE rn <= 3
ORDER BY admission_type, rn;

-- Q14: Patient level - do frequent patients drive readmissions? (CTE on patient-level stats)
WITH patient_stats AS (
    SELECT patient_nbr,
           COUNT(*) AS visits,
           SUM(readmitted_30d) AS readmissions
    FROM encounters
    GROUP BY patient_nbr
)
SELECT CASE WHEN visits = 1 THEN '1 visit'
            WHEN visits <= 3 THEN '2-3 visits'
            ELSE '4+ visits' END AS patient_group,
       COUNT(*) AS patients,
       SUM(visits) AS encounters,
       ROUND(100 * SUM(visits) / SUM(SUM(visits)) OVER (), 2) AS pct_of_encounters,
       SUM(readmissions) AS readmissions,
       ROUND(100 * SUM(readmissions) / SUM(SUM(readmissions)) OVER (), 2) AS pct_of_readmissions,
       ROUND(100 * SUM(readmissions) / SUM(visits), 2) AS readmit_rate_pct
FROM patient_stats
GROUP BY patient_group
ORDER BY MIN(visits);

-- Q15: Rule-based risk score and how well it concentrates readmissions (CTE + lift)
WITH scored AS (
    SELECT readmitted_30d,
           (CASE WHEN number_inpatient >= 2 THEN 2 WHEN number_inpatient = 1 THEN 1 ELSE 0 END)
         + (CASE WHEN number_emergency >= 1 THEN 1 ELSE 0 END)
         + (CASE WHEN discharge_category = 'Facility transfer' THEN 1 ELSE 0 END)
         + (CASE WHEN number_diagnoses >= 9 THEN 1 ELSE 0 END)
         + (CASE WHEN time_in_hospital >= 7 THEN 1 ELSE 0 END) AS risk_score
    FROM vw_encounter_details
)
SELECT risk_score,
       COUNT(*) AS encounters,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_encounters,
       SUM(readmitted_30d) AS readmitted_30d,
       ROUND(100 * SUM(readmitted_30d) / SUM(SUM(readmitted_30d)) OVER (), 2) AS pct_of_readmissions,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct,
       ROUND(AVG(readmitted_30d) / (SELECT AVG(readmitted_30d) FROM encounters), 2) AS lift_vs_overall
FROM scored
GROUP BY risk_score
ORDER BY risk_score;

-- Q16: Equity view - readmission rate by race and gender (patients with missing race shown as Unknown)
SELECT race, gender,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
WHERE gender IN ('Male', 'Female')
GROUP BY race, gender
HAVING COUNT(*) >= 100
ORDER BY race, gender;

-- Q17: Top 10 primary diagnosis codes by readmission rate (at least 300 encounters)
SELECT diag_1 AS icd9_code,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM encounters
WHERE diag_1 IS NOT NULL
GROUP BY diag_1
HAVING COUNT(*) >= 300
ORDER BY readmit_rate_pct DESC
LIMIT 10;

-- Q18: Number of prescribed drugs vs readmission
SELECT CASE WHEN drug_count = 0 THEN '0 drugs'
            WHEN drug_count = 1 THEN '1 drug'
            ELSE '2+ drugs' END AS prescribed_drugs,
       COUNT(*) AS encounters,
       ROUND(100 * AVG(readmitted_30d), 2) AS readmit_rate_pct
FROM vw_encounter_details
GROUP BY prescribed_drugs
ORDER BY MIN(drug_count);
