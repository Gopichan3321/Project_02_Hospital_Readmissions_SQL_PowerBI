-- ============================================================
-- File 02: load the raw CSV into staging, then clean and transform into the model
-- Run from the project root folder so the relative CSV path works.
-- Needs: SET GLOBAL local_infile = 1 (server) and --local-infile=1 (client)
-- ============================================================
USE hospital_readmissions;

TRUNCATE TABLE stg_diabetic_data;

LOAD DATA LOCAL INFILE 'data/raw/diabetic_data.csv'
INTO TABLE stg_diabetic_data
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Patients: one row per patient. Race and gender are not always the same across a patient's rows,
-- so MAX() is used to pick one value deterministically. Missing values become 'Unknown'.
INSERT INTO patients (patient_nbr, race, gender)
SELECT CAST(patient_nbr AS UNSIGNED),
       COALESCE(MAX(NULLIF(race, '?')), 'Unknown'),
       COALESCE(MAX(NULLIF(gender, 'Unknown/Invalid')), 'Unknown')
FROM stg_diabetic_data
GROUP BY patient_nbr;

-- Encounters: cast types, turn '?' into NULL, remove the Windows carriage return (\r) from the last CSV column,
-- and create the 30-day readmission flag.
-- The 'weight' column is dropped because about 97 percent of values are missing.
INSERT INTO encounters
SELECT CAST(encounter_id AS UNSIGNED),
       CAST(patient_nbr AS UNSIGNED),
       age,
       CAST(admission_type_id AS UNSIGNED),
       CAST(discharge_disposition_id AS UNSIGNED),
       CAST(admission_source_id AS UNSIGNED),
       CAST(time_in_hospital AS UNSIGNED),
       NULLIF(payer_code, '?'),
       NULLIF(medical_specialty, '?'),
       CAST(num_lab_procedures AS UNSIGNED),
       CAST(num_procedures AS UNSIGNED),
       CAST(num_medications AS UNSIGNED),
       CAST(number_outpatient AS UNSIGNED),
       CAST(number_emergency AS UNSIGNED),
       CAST(number_inpatient AS UNSIGNED),
       NULLIF(diag_1, '?'),
       NULLIF(diag_2, '?'),
       NULLIF(diag_3, '?'),
       CAST(number_diagnoses AS UNSIGNED),
       NULLIF(max_glu_serum, 'None'),
       NULLIF(A1Cresult, 'None'),
       change_flag,
       diabetesMed,
       TRIM(TRAILING '\r' FROM readmitted),
       CASE WHEN TRIM(TRAILING '\r' FROM readmitted) = '<30' THEN 1 ELSE 0 END
FROM stg_diabetic_data;

-- Medications: unpivot the 23 drug columns into rows (only drugs that were actually prescribed)
INSERT INTO encounter_medications (encounter_id, drug_name, dosage_status)
SELECT encounter_id, 'metformin', metformin FROM stg_diabetic_data WHERE metformin <> 'No'
UNION ALL
SELECT encounter_id, 'repaglinide', repaglinide FROM stg_diabetic_data WHERE repaglinide <> 'No'
UNION ALL
SELECT encounter_id, 'nateglinide', nateglinide FROM stg_diabetic_data WHERE nateglinide <> 'No'
UNION ALL
SELECT encounter_id, 'chlorpropamide', chlorpropamide FROM stg_diabetic_data WHERE chlorpropamide <> 'No'
UNION ALL
SELECT encounter_id, 'glimepiride', glimepiride FROM stg_diabetic_data WHERE glimepiride <> 'No'
UNION ALL
SELECT encounter_id, 'acetohexamide', acetohexamide FROM stg_diabetic_data WHERE acetohexamide <> 'No'
UNION ALL
SELECT encounter_id, 'glipizide', glipizide FROM stg_diabetic_data WHERE glipizide <> 'No'
UNION ALL
SELECT encounter_id, 'glyburide', glyburide FROM stg_diabetic_data WHERE glyburide <> 'No'
UNION ALL
SELECT encounter_id, 'tolbutamide', tolbutamide FROM stg_diabetic_data WHERE tolbutamide <> 'No'
UNION ALL
SELECT encounter_id, 'pioglitazone', pioglitazone FROM stg_diabetic_data WHERE pioglitazone <> 'No'
UNION ALL
SELECT encounter_id, 'rosiglitazone', rosiglitazone FROM stg_diabetic_data WHERE rosiglitazone <> 'No'
UNION ALL
SELECT encounter_id, 'acarbose', acarbose FROM stg_diabetic_data WHERE acarbose <> 'No'
UNION ALL
SELECT encounter_id, 'miglitol', miglitol FROM stg_diabetic_data WHERE miglitol <> 'No'
UNION ALL
SELECT encounter_id, 'troglitazone', troglitazone FROM stg_diabetic_data WHERE troglitazone <> 'No'
UNION ALL
SELECT encounter_id, 'tolazamide', tolazamide FROM stg_diabetic_data WHERE tolazamide <> 'No'
UNION ALL
SELECT encounter_id, 'examide', examide FROM stg_diabetic_data WHERE examide <> 'No'
UNION ALL
SELECT encounter_id, 'citoglipton', citoglipton FROM stg_diabetic_data WHERE citoglipton <> 'No'
UNION ALL
SELECT encounter_id, 'insulin', insulin FROM stg_diabetic_data WHERE insulin <> 'No'
UNION ALL
SELECT encounter_id, 'glyburide_metformin', glyburide_metformin FROM stg_diabetic_data WHERE glyburide_metformin <> 'No'
UNION ALL
SELECT encounter_id, 'glipizide_metformin', glipizide_metformin FROM stg_diabetic_data WHERE glipizide_metformin <> 'No'
UNION ALL
SELECT encounter_id, 'glimepiride_pioglitazone', glimepiride_pioglitazone FROM stg_diabetic_data WHERE glimepiride_pioglitazone <> 'No'
UNION ALL
SELECT encounter_id, 'metformin_rosiglitazone', metformin_rosiglitazone FROM stg_diabetic_data WHERE metformin_rosiglitazone <> 'No'
UNION ALL
SELECT encounter_id, 'metformin_pioglitazone', metformin_pioglitazone FROM stg_diabetic_data WHERE metformin_pioglitazone <> 'No';
