USE hospital_readmissions;

/*
================================================================================
VIEW: vw_encounter_analytics
================================================================================
WHY I CREATED THIS VIEW:
  Because this database is normalized into 7 separate tables, rewriting the 
  same 7-table JOIN every time I want to explore the data is repetitive and 
  easy to mess up.

  This view combines all 7 tables into one clean, readable "virtual table" 
  (1 row per hospital visit = 101,766 rows total) so I can jump straight into 
  SQL analysis or pull the data into Python without repeating join logic.

THINGS TO KEEP IN MIND (HOW THE JOINS WORK):
  1. Preventing Duplicate Rows (Fan-Out Trap): A single hospital visit can have 
     up to 3 diagnoses in ENCOUNTER_DIAGNOSES. If I joined that table without 
     filtering, visits with 3 diagnoses would get counted 3 times and throw off 
     readmission rates. Filtering to diagnosis_rank = 1 keeps it strictly at 
     1 row per visit.
  2. Keeping All 101,766 Visits (LEFT JOIN + COALESCE): There are 21 visits in 
     the dataset where the primary diagnosis (rank 1) was missing. Using a 
     LEFT JOIN instead of an INNER JOIN keeps those 21 patients in the dataset, 
     and COALESCE labels their missing primary diagnosis as 'Unknown'.
================================================================================
*/

CREATE OR REPLACE VIEW vw_encounter_analytics AS
SELECT 
    -- Encounter & Patient Demographics
    -- Links each hospital stay to static patient attributes (race, gender) and point-in-time age bracket at admission
    e.encounter_id,
    e.patient_nbr,
    p.race,
    p.gender,
    e.age_group,
    
    -- Admission & Discharge Context (Decoded Lookup Values)
    -- Replaces numeric foreign key IDs (1, 2, 3...) with plain-English labels from the 3 lookup tables
    -- Aliased to prevent duplicate 'description' names
    atype.description AS admission_type,
    dd.description AS discharge_disposition,
    asrc.description AS admission_source,
   
    
    -- Hospital Utilization & Clinical Complexity
    -- Tracks inpatient length of stay, procedures, medication volume, and prior healthcare utilization (outpatient, ER, inpatient visits)
    e.time_in_hospital,
    e.num_lab_procedures,
    e.num_procedures,
    e.num_medications,
    e.number_outpatient,
    e.number_emergency,
    e.number_inpatient,
    e.number_diagnoses,
    
    -- Primary Diagnosis (Rank 1 Only)
    -- Captures the admitting diagnosis for hospitalization; COALESCE ensures the 21 encounter visits missing a primary diagnosis  display 'Unknown' instead of NULL
    COALESCE(ed.icd9_code, 'Unknown') AS primary_icd9_code,
    COALESCE(ed.diagnosis_category, 'Unknown') AS primary_diagnosis_category,
    
    -- Glycemic Labs & Diabetes Medication Management
    -- Pulls 1-to-1 lab results ('Not Tested' if not ordered) and medication adjustments from ENCOUNTER_MEDS_LABS
    eml.max_glu_serum,
    eml.a1c_result,
    eml.insulin_regimen,
    eml.med_changed,
    eml.diabetes_med_prescribed,
    
    -- Readmission Outcome Targets
    -- Provides both the 3-category label ('<30', '>30', 'NO') and the binary 
    -- 1/0 flag created in Python during ETL to easily calculate readmission rate 
    e.readmitted_status,
    e.readmitted_30d_flag

FROM ENCOUNTERS e
INNER JOIN PATIENTS p 
    ON e.patient_nbr = p.patient_nbr
INNER JOIN ADMISSION_TYPES atype 
    ON e.admission_type_id = atype.admission_type_id
INNER JOIN DISCHARGE_DISPOSITIONS dd 
    ON e.discharge_disposition_id = dd.discharge_disposition_id
INNER JOIN ADMISSION_SOURCES asrc 
    ON e.admission_source_id = asrc.admission_source_id
INNER JOIN ENCOUNTER_MEDS_LABS eml 
    ON e.encounter_id = eml.encounter_id
LEFT JOIN ENCOUNTER_DIAGNOSES ed 
    ON e.encounter_id = ed.encounter_id 
    AND ed.diagnosis_rank = 1;
