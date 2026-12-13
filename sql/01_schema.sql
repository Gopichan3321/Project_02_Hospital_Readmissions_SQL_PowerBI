-- ============================================================
-- Project 2 - Hospital Patient Admissions & Readmissions (SQL + Power BI)
-- File 01: database, tables, and lookup (dimension) data
-- Target: MySQL 8.0 (also runs on MariaDB 10.5+)
-- ============================================================
CREATE DATABASE IF NOT EXISTS hospital_readmissions;
USE hospital_readmissions;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW  IF EXISTS vw_medications_flat;
DROP VIEW  IF EXISTS vw_encounter_details;
DROP TABLE IF EXISTS encounter_medications;
DROP TABLE IF EXISTS encounters;
DROP TABLE IF EXISTS patients;
DROP TABLE IF EXISTS dim_admission_type;
DROP TABLE IF EXISTS dim_discharge_disposition;
DROP TABLE IF EXISTS dim_admission_source;
DROP TABLE IF EXISTS stg_diabetic_data;
SET FOREIGN_KEY_CHECKS = 1;

-- Staging table: raw CSV loaded as text exactly as it comes (cleaning happens in file 02)
CREATE TABLE stg_diabetic_data (
    encounter_id VARCHAR(20),
    patient_nbr VARCHAR(20),
    race VARCHAR(20),
    gender VARCHAR(20),
    age VARCHAR(20),
    weight VARCHAR(20),
    admission_type_id VARCHAR(20),
    discharge_disposition_id VARCHAR(20),
    admission_source_id VARCHAR(20),
    time_in_hospital VARCHAR(20),
    payer_code VARCHAR(20),
    medical_specialty VARCHAR(60),
    num_lab_procedures VARCHAR(20),
    num_procedures VARCHAR(20),
    num_medications VARCHAR(20),
    number_outpatient VARCHAR(20),
    number_emergency VARCHAR(20),
    number_inpatient VARCHAR(20),
    diag_1 VARCHAR(20),
    diag_2 VARCHAR(20),
    diag_3 VARCHAR(20),
    number_diagnoses VARCHAR(20),
    max_glu_serum VARCHAR(20),
    A1Cresult VARCHAR(20),
    metformin VARCHAR(20),
    repaglinide VARCHAR(20),
    nateglinide VARCHAR(20),
    chlorpropamide VARCHAR(20),
    glimepiride VARCHAR(20),
    acetohexamide VARCHAR(20),
    glipizide VARCHAR(20),
    glyburide VARCHAR(20),
    tolbutamide VARCHAR(20),
    pioglitazone VARCHAR(20),
    rosiglitazone VARCHAR(20),
    acarbose VARCHAR(20),
    miglitol VARCHAR(20),
    troglitazone VARCHAR(20),
    tolazamide VARCHAR(20),
    examide VARCHAR(20),
    citoglipton VARCHAR(20),
    insulin VARCHAR(20),
    glyburide_metformin VARCHAR(20),
    glipizide_metformin VARCHAR(20),
    glimepiride_pioglitazone VARCHAR(20),
    metformin_rosiglitazone VARCHAR(20),
    metformin_pioglitazone VARCHAR(20),
    change_flag VARCHAR(20),
    diabetesMed VARCHAR(20),
    readmitted VARCHAR(20)
);

-- Lookup tables (values follow the IDS_mapping.csv documentation of the UCI dataset)
CREATE TABLE dim_admission_type (
    admission_type_id TINYINT PRIMARY KEY,
    admission_type    VARCHAR(40) NOT NULL
);
CREATE TABLE dim_discharge_disposition (
    discharge_disposition_id TINYINT PRIMARY KEY,
    discharge_disposition    VARCHAR(120) NOT NULL,
    discharge_category       VARCHAR(40)  NOT NULL   -- grouping added for analysis
);
CREATE TABLE dim_admission_source (
    admission_source_id TINYINT PRIMARY KEY,
    admission_source    VARCHAR(100) NOT NULL,
    source_category     VARCHAR(40)  NOT NULL       -- grouping added for analysis
);

-- Core tables (normalized model)
CREATE TABLE patients (
    patient_nbr INT PRIMARY KEY,
    race        VARCHAR(30) NOT NULL,
    gender      VARCHAR(10) NOT NULL
);

CREATE TABLE encounters (
    encounter_id             INT PRIMARY KEY,
    patient_nbr              INT NOT NULL,
    age_band                 VARCHAR(10) NOT NULL,
    admission_type_id        TINYINT NOT NULL,
    discharge_disposition_id TINYINT NOT NULL,
    admission_source_id      TINYINT NOT NULL,
    time_in_hospital         TINYINT NOT NULL,
    payer_code               VARCHAR(5),
    medical_specialty        VARCHAR(60),
    num_lab_procedures       SMALLINT NOT NULL,
    num_procedures           TINYINT  NOT NULL,
    num_medications          SMALLINT NOT NULL,
    number_outpatient        SMALLINT NOT NULL,
    number_emergency         SMALLINT NOT NULL,
    number_inpatient         SMALLINT NOT NULL,
    diag_1                   VARCHAR(10),
    diag_2                   VARCHAR(10),
    diag_3                   VARCHAR(10),
    number_diagnoses         TINYINT NOT NULL,
    max_glu_serum            VARCHAR(10),
    a1c_result               VARCHAR(10),
    med_changed              VARCHAR(3) NOT NULL,
    diabetes_med             VARCHAR(3) NOT NULL,
    readmitted               VARCHAR(3) NOT NULL,   -- NO, >30, <30
    readmitted_30d           TINYINT NOT NULL,      -- 1 if readmitted within 30 days
    CONSTRAINT fk_enc_patient FOREIGN KEY (patient_nbr) REFERENCES patients (patient_nbr),
    CONSTRAINT fk_enc_adm_type FOREIGN KEY (admission_type_id) REFERENCES dim_admission_type (admission_type_id),
    CONSTRAINT fk_enc_discharge FOREIGN KEY (discharge_disposition_id) REFERENCES dim_discharge_disposition (discharge_disposition_id),
    CONSTRAINT fk_enc_source FOREIGN KEY (admission_source_id) REFERENCES dim_admission_source (admission_source_id),
    INDEX idx_enc_patient (patient_nbr),
    INDEX idx_enc_readmit (readmitted_30d),
    INDEX idx_enc_specialty (medical_specialty)
);

-- One row per encounter and drug that was prescribed (status Up, Down or Steady)
CREATE TABLE encounter_medications (
    encounter_id  INT NOT NULL,
    drug_name     VARCHAR(40) NOT NULL,
    dosage_status VARCHAR(10) NOT NULL,
    PRIMARY KEY (encounter_id, drug_name),
    CONSTRAINT fk_med_encounter FOREIGN KEY (encounter_id) REFERENCES encounters (encounter_id)
);

INSERT INTO dim_admission_type (admission_type_id, admission_type) VALUES
(1, 'Emergency'),
(2, 'Urgent'),
(3, 'Elective'),
(4, 'Newborn'),
(5, 'Not Available'),
(6, 'NULL'),
(7, 'Trauma Center'),
(8, 'Not Mapped');

INSERT INTO dim_discharge_disposition (discharge_disposition_id, discharge_disposition, discharge_category) VALUES
(1, 'Discharged to home', 'Home'),
(2, 'Discharged/transferred to another short term hospital', 'Facility transfer'),
(3, 'Discharged/transferred to SNF', 'Facility transfer'),
(4, 'Discharged/transferred to ICF', 'Facility transfer'),
(5, 'Discharged/transferred to another type of inpatient care institution', 'Facility transfer'),
(6, 'Discharged/transferred to home with home health service', 'Home health'),
(7, 'Left AMA', 'Left AMA'),
(8, 'Discharged/transferred to home under care of Home IV provider', 'Home health'),
(9, 'Admitted as an inpatient to this hospital', 'Still inpatient / outpatient'),
(10, 'Neonate discharged to another hospital for neonatal aftercare', 'Facility transfer'),
(11, 'Expired', 'Expired / Hospice'),
(12, 'Still patient or expected to return for outpatient services', 'Still inpatient / outpatient'),
(13, 'Hospice / home', 'Expired / Hospice'),
(14, 'Hospice / medical facility', 'Expired / Hospice'),
(15, 'Discharged/transferred within this institution to Medicare approved swing bed', 'Facility transfer'),
(16, 'Discharged/transferred/referred to another institution for outpatient services', 'Facility transfer'),
(17, 'Discharged/transferred/referred to this institution for outpatient services', 'Facility transfer'),
(18, 'NULL', 'Unknown'),
(19, 'Expired at home (Medicaid only, hospice)', 'Expired / Hospice'),
(20, 'Expired in a medical facility (Medicaid only, hospice)', 'Expired / Hospice'),
(21, 'Expired, place unknown (Medicaid only, hospice)', 'Expired / Hospice'),
(22, 'Discharged/transferred to another rehab facility including rehab units of a hospital', 'Facility transfer'),
(23, 'Discharged/transferred to a long term care hospital', 'Facility transfer'),
(24, 'Discharged/transferred to a nursing facility certified under Medicaid but not Medicare', 'Facility transfer'),
(25, 'Not Mapped', 'Unknown'),
(26, 'Unknown/Invalid', 'Unknown'),
(27, 'Discharged/transferred to a federal health care facility', 'Facility transfer'),
(28, 'Discharged/transferred/referred to a psychiatric hospital', 'Facility transfer'),
(29, 'Discharged/transferred to a Critical Access Hospital (CAH)', 'Facility transfer'),
(30, 'Discharged/transferred to another type of health care institution not defined elsewhere', 'Facility transfer');

INSERT INTO dim_admission_source (admission_source_id, admission_source, source_category) VALUES
(1, 'Physician Referral', 'Referral'),
(2, 'Clinic Referral', 'Referral'),
(3, 'HMO Referral', 'Referral'),
(4, 'Transfer from a hospital', 'Transfer'),
(5, 'Transfer from a Skilled Nursing Facility (SNF)', 'Transfer'),
(6, 'Transfer from another health care facility', 'Transfer'),
(7, 'Emergency Room', 'Emergency Room'),
(8, 'Court/Law Enforcement', 'Law Enforcement'),
(9, 'Not Available', 'Unknown'),
(10, 'Transfer from critical access hospital', 'Transfer'),
(11, 'Normal Delivery', 'Birth'),
(12, 'Premature Delivery', 'Birth'),
(13, 'Sick Baby', 'Birth'),
(14, 'Extramural Birth', 'Birth'),
(15, 'Not Available', 'Unknown'),
(17, 'NULL', 'Unknown'),
(18, 'Transfer from another home health agency', 'Transfer'),
(19, 'Readmission to same home health agency', 'Transfer'),
(20, 'Not Mapped', 'Unknown'),
(21, 'Unknown/Invalid', 'Unknown'),
(22, 'Transfer from hospital inpatient (same facility, separate claim)', 'Transfer'),
(23, 'Born inside this hospital', 'Birth'),
(24, 'Born outside this hospital', 'Birth'),
(25, 'Transfer from ambulatory surgery center', 'Transfer'),
(26, 'Transfer from hospice', 'Transfer');
