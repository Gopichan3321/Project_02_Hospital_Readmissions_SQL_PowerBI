-- ============================================================
-- File 03: data quality checks (run after file 02)
-- Each block starts with a marker line "-- DQxx: title"
-- ============================================================
USE hospital_readmissions;

-- DQ01: Row counts at each stage (all numbers should match)
SELECT 'staging rows' AS check_name, COUNT(*) AS value FROM stg_diabetic_data
UNION ALL SELECT 'encounters', COUNT(*) FROM encounters
UNION ALL SELECT 'patients', COUNT(*) FROM patients
UNION ALL SELECT 'encounter_medications', COUNT(*) FROM encounter_medications;

-- DQ02: Duplicate encounter IDs in staging (expected 0)
SELECT COUNT(*) - COUNT(DISTINCT encounter_id) AS duplicate_encounters FROM stg_diabetic_data;

-- DQ03: Missing values per column (raw '?' or 'None' in staging)
SELECT 'race' AS column_name, SUM(race = '?') AS missing, ROUND(100 * AVG(race = '?'), 2) AS missing_pct FROM stg_diabetic_data
UNION ALL SELECT 'weight', SUM(weight = '?'), ROUND(100 * AVG(weight = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'payer_code', SUM(payer_code = '?'), ROUND(100 * AVG(payer_code = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'medical_specialty', SUM(medical_specialty = '?'), ROUND(100 * AVG(medical_specialty = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'diag_1', SUM(diag_1 = '?'), ROUND(100 * AVG(diag_1 = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'diag_2', SUM(diag_2 = '?'), ROUND(100 * AVG(diag_2 = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'diag_3', SUM(diag_3 = '?'), ROUND(100 * AVG(diag_3 = '?'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'max_glu_serum (not tested)', SUM(max_glu_serum = 'None'), ROUND(100 * AVG(max_glu_serum = 'None'), 2) FROM stg_diabetic_data
UNION ALL SELECT 'A1Cresult (not tested)', SUM(A1Cresult = 'None'), ROUND(100 * AVG(A1Cresult = 'None'), 2) FROM stg_diabetic_data;

-- DQ04: Orphan foreign keys (expected 0 for every row)
SELECT 'encounters without patient' AS check_name, COUNT(*) AS orphans
FROM encounters e LEFT JOIN patients p ON p.patient_nbr = e.patient_nbr WHERE p.patient_nbr IS NULL
UNION ALL
SELECT 'encounters without admission type', COUNT(*)
FROM encounters e LEFT JOIN dim_admission_type d ON d.admission_type_id = e.admission_type_id WHERE d.admission_type_id IS NULL
UNION ALL
SELECT 'encounters without discharge disposition', COUNT(*)
FROM encounters e LEFT JOIN dim_discharge_disposition d ON d.discharge_disposition_id = e.discharge_disposition_id WHERE d.discharge_disposition_id IS NULL
UNION ALL
SELECT 'encounters without admission source', COUNT(*)
FROM encounters e LEFT JOIN dim_admission_source d ON d.admission_source_id = e.admission_source_id WHERE d.admission_source_id IS NULL;

-- DQ05: Value range checks (length of stay must be 1 to 14 days, readmitted must be one of 3 values)
SELECT MIN(time_in_hospital) AS min_los, MAX(time_in_hospital) AS max_los,
       SUM(readmitted NOT IN ('NO', '>30', '<30')) AS invalid_readmitted_values,
       SUM(number_diagnoses = 0) AS zero_diagnoses
FROM encounters;

-- DQ06: Patients whose race differs between their encounters (resolved with MAX in file 02)
SELECT COUNT(*) AS patients_with_conflicting_race
FROM (SELECT patient_nbr FROM stg_diabetic_data WHERE race <> '?' GROUP BY patient_nbr HAVING COUNT(DISTINCT race) > 1) t;

-- DQ07: Logical inconsistency - patients who died or went to hospice cannot be readmitted, but some rows say they were
SELECT d.discharge_category, e.readmitted, COUNT(*) AS encounters
FROM encounters e
JOIN dim_discharge_disposition d ON d.discharge_disposition_id = e.discharge_disposition_id
WHERE d.discharge_category = 'Expired / Hospice'
GROUP BY d.discharge_category, e.readmitted
ORDER BY e.readmitted;
