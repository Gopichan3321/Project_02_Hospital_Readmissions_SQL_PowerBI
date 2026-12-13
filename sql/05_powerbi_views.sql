-- ============================================================
-- File 05: reporting views used by Power BI (run after file 02)
-- ============================================================
USE hospital_readmissions;

DROP VIEW IF EXISTS vw_medications_flat;
DROP VIEW IF EXISTS vw_encounter_details;

-- One flat row per encounter with readable labels and derived analysis columns
CREATE VIEW vw_encounter_details AS
SELECT
    e.encounter_id,
    e.patient_nbr,
    p.race,
    p.gender,
    e.age_band,
    REPLACE(REPLACE(REPLACE(e.age_band, '[', ''), ')', ''), '-', ' to ') AS age_group,
    CAST(SUBSTRING(e.age_band, 2, LOCATE('-', e.age_band) - 2) AS UNSIGNED) AS age_sort,
    atype.admission_type,
    dd.discharge_disposition,
    dd.discharge_category,
    s.admission_source,
    s.source_category,
    e.time_in_hospital,
    CASE WHEN e.time_in_hospital <= 3 THEN '1-3 days'
         WHEN e.time_in_hospital <= 7 THEN '4-7 days'
         ELSE '8-14 days' END AS los_band,
    COALESCE(e.medical_specialty, 'Unknown') AS medical_specialty,
    e.payer_code,
    e.num_lab_procedures,
    e.num_procedures,
    e.num_medications,
    e.number_outpatient,
    e.number_emergency,
    e.number_inpatient,
    CASE WHEN e.number_inpatient >= 3 THEN '3+' ELSE CAST(e.number_inpatient AS CHAR) END AS prior_inpatient_bucket,
    e.diag_1,
    CASE
        WHEN e.diag_1 IS NULL THEN 'Unknown'
        WHEN e.diag_1 REGEXP '^[VE]' THEN 'Other'
        WHEN e.diag_1 LIKE '250%' THEN 'Diabetes'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 390 AND 459 OR FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) = 785 THEN 'Circulatory'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 460 AND 519 OR FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) = 786 THEN 'Respiratory'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 520 AND 579 OR FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) = 787 THEN 'Digestive'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 800 AND 999 THEN 'Injury'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 710 AND 739 THEN 'Musculoskeletal'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 580 AND 629 OR FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) = 788 THEN 'Genitourinary'
        WHEN FLOOR(CAST(e.diag_1 AS DECIMAL(6,2))) BETWEEN 140 AND 239 THEN 'Neoplasms'
        ELSE 'Other'
    END AS primary_diagnosis_group,
    e.number_diagnoses,
    COALESCE(e.max_glu_serum, 'Not tested') AS glucose_serum_result,
    COALESCE(e.a1c_result, 'Not tested')    AS a1c_result,
    CASE WHEN e.a1c_result IS NULL THEN 'Not tested' ELSE 'Tested' END AS a1c_tested,
    CASE WHEN e.med_changed = 'Ch' THEN 'Changed' ELSE 'No change' END AS medication_change,
    e.diabetes_med,
    COALESCE(ins.dosage_status, 'No') AS insulin_status,
    COALESCE(mc.drug_count, 0) AS drug_count,
    e.readmitted,
    e.readmitted_30d,
    CASE WHEN dd.discharge_category = 'Expired / Hospice' THEN 0 ELSE 1 END AS readmission_eligible
FROM encounters e
JOIN patients p                      ON p.patient_nbr = e.patient_nbr
JOIN dim_admission_type atype           ON atype.admission_type_id = e.admission_type_id
JOIN dim_discharge_disposition dd    ON dd.discharge_disposition_id = e.discharge_disposition_id
JOIN dim_admission_source s          ON s.admission_source_id = e.admission_source_id
LEFT JOIN encounter_medications ins  ON ins.encounter_id = e.encounter_id AND ins.drug_name = 'insulin'
LEFT JOIN (SELECT encounter_id, COUNT(*) AS drug_count FROM encounter_medications GROUP BY encounter_id) mc
       ON mc.encounter_id = e.encounter_id;

-- One row per prescribed drug per encounter (for medication analysis in Power BI)
CREATE VIEW vw_medications_flat AS
SELECT m.encounter_id, m.drug_name, m.dosage_status, v.age_group, v.readmitted_30d
FROM encounter_medications m
JOIN vw_encounter_details v ON v.encounter_id = m.encounter_id;
