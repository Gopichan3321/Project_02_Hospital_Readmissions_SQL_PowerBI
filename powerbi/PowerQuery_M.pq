// ============================================================
// Project 2 - Hospital Patient Admissions & Readmissions (SQL + Power BI)
// Power Query (M) for the two flat tables exported from the SQL views.
// Create two queries (Home > Transform data > New Source > Blank Query > Advanced Editor):
//   1) Encounters   (this first script)
//   2) Medications  (second script below)
// Replace the folder path with the path of data/powerbi_tables on your computer.
// ============================================================

// ---------------- Query 1: Encounters ----------------
let
    Source   = Csv.Document(File.Contents("C:\Projects\Project_02\data\powerbi_tables\vw_encounter_details.csv"),
                            [Delimiter = ",", Columns = 36, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
    Typed    = Table.TransformColumnTypes(Promoted, {
        {"encounter_id", Int64.Type},
        {"patient_nbr", Int64.Type},
        {"race", type text},
        {"gender", type text},
        {"age_band", type text},
        {"age_group", type text},
        {"age_sort", Int64.Type},
        {"admission_type", type text},
        {"discharge_disposition", type text},
        {"discharge_category", type text},
        {"admission_source", type text},
        {"source_category", type text},
        {"time_in_hospital", Int64.Type},
        {"los_band", type text},
        {"medical_specialty", type text},
        {"payer_code", type text},
        {"num_lab_procedures", Int64.Type},
        {"num_procedures", Int64.Type},
        {"num_medications", Int64.Type},
        {"number_outpatient", Int64.Type},
        {"number_emergency", Int64.Type},
        {"number_inpatient", Int64.Type},
        {"prior_inpatient_bucket", type text},
        {"diag_1", type text},
        {"primary_diagnosis_group", type text},
        {"number_diagnoses", Int64.Type},
        {"glucose_serum_result", type text},
        {"a1c_result", type text},
        {"a1c_tested", type text},
        {"medication_change", type text},
        {"diabetes_med", type text},
        {"insulin_status", type text},
        {"drug_count", Int64.Type},
        {"readmitted", type text},
        {"readmitted_30d", Int64.Type},
        {"readmission_eligible", Int64.Type}
    }),
    // Data quality guard: keep rows that have an encounter id
    Result   = Table.SelectRows(Typed, each [encounter_id] <> null)
in
    Result

// ---------------- Query 2: Medications ----------------
// let
//     Source   = Csv.Document(File.Contents("C:\Projects\Project_02\data\powerbi_tables\vw_medications_flat.csv"),
//                             [Delimiter = ",", Columns = 5, Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
//     Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),
//     Typed    = Table.TransformColumnTypes(Promoted, {
//         {"encounter_id", Int64.Type},
        {"drug_name", type text},
        {"dosage_status", type text},
        {"age_group", type text},
        {"readmitted_30d", Int64.Type}
//     })
// in
//     Typed

// Alternative (direct database connection instead of CSV files):
//   Get data > MySQL database > Server: localhost, Database: hospital_readmissions
//   > select the views vw_encounter_details and vw_medications_flat > Load.
