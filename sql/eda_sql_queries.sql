/*
================================================================================
UCI Diabetes 130-US Hospitals — Exploratory Data Analysis (SQL)
================================================================================
Goal: Explore 30-day hospital readmission patterns across diabetes cohorts
using evidence-based clinical questions before moving into Python for
statistical testing and visualization.

Literature Anchors:
1. Rubin et al. (2023) — Primary diagnosis & diabetes cohort comparisons
2. Strack et al. (2014) — HbA1c testing, LOS, and complexity by diabetes role
3. Karunakaran et al. (2024) — Medication changes and insulin titration
4. ADA Standards of Care (2026) — Discharge disposition and care transitions

Note: Uses the encounter_diabetes_role CTE to assign each encounter to a
single role and prevent double-counting across diagnosis ranks.
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 1 (Inspired by Rubin et al., 2023)
How do average length of stay, 30-day readmission rates, and encounter counts
compare across primary diagnosis categories?
--------------------------------------------------------------------------------
*/
SELECT
    primary_diagnosis_category,
    AVG(time_in_hospital),
    ROUND(AVG(readmitted_30d_flag) * 100, 2) AS readmit_30d_pct,
    COUNT(*) AS total_encounters
FROM vw_encounter_analytics
GROUP BY primary_diagnosis_category
ORDER BY readmit_30d_pct DESC;

/*
================================================================================
Diabetes stands out among major categories with thousands of visits:
Diabetes has the highest 30-day readmission rate at 12.98% across 8,757 encounters
(above the overall 11.16% dataset average, and higher than large groups like Circulatory
at 11.45% across 30,437 encounters and Respiratory at 9.73% across 14,423 encounters).
That lines up nicely with Rubin et al. (2023) looking closely at primary diabetes admissions.
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 2 (Inspired by Strack et al., 2014)
How do HbA1c results and 30-day readmission rates compare across the major
primary diagnosis categories (Diabetes, Circulatory, Respiratory)?
--------------------------------------------------------------------------------
*/
SELECT
    primary_diagnosis_category,
    COUNT(*),
    a1c_result,
    ROUND(AVG(readmitted_30d_flag) * 100, 2) AS readmit_30d_pct
FROM vw_encounter_analytics
WHERE primary_diagnosis_category IN ('Diabetes', 'Circulatory', 'Respiratory')
GROUP BY primary_diagnosis_category, a1c_result
ORDER BY
    primary_diagnosis_category,
    CASE a1c_result
        WHEN 'Not Tested' THEN 1
        WHEN 'Norm'       THEN 2
        WHEN '>7'         THEN 3
        WHEN '>8'         THEN 4
        ELSE 5
    END;

/*
================================================================================
Diabetes + Not Tested is 14.56% across 6,001 encounters, which is higher than every
other Diabetes row (including >8 at 8.56%) and higher than Not Tested in Circulatory (11.54%)
and Respiratory (10.24%).
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 3 (Inspired by Rubin et al., 2023 & Strack et al., 2014)
How do encounter volume and 30-day readmission rates compare between Primary
Diabetes and Secondary/Tertiary Only across HbA1c result buckets?
--------------------------------------------------------------------------------
*/
WITH encounter_diabetes_role AS (
    SELECT
        encounter_id,
        MAX(CASE WHEN diagnosis_rank = 1 AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_primary_dm,
        MAX(CASE WHEN diagnosis_rank IN (2, 3) AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_secondary_dm
    FROM ENCOUNTER_DIAGNOSES
    GROUP BY encounter_id
)
SELECT
    CASE
        WHEN edr.has_primary_dm = 1 THEN 'Primary Diabetes'
        WHEN edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1 THEN 'Secondary/Tertiary Only'
        ELSE 'Other / None'
    END AS diabetes_role,
    eml.a1c_result,
    COUNT(*) AS total_encounters,
    ROUND(AVG(e.readmitted_30d_flag) * 100, 2) AS readmit_30d_pct
FROM ENCOUNTERS e
INNER JOIN ENCOUNTER_MEDS_LABS eml
    ON e.encounter_id = eml.encounter_id
LEFT JOIN encounter_diabetes_role edr
    ON e.encounter_id = edr.encounter_id
WHERE
    edr.has_primary_dm = 1
    OR (edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1)
GROUP BY
    diabetes_role,
    eml.a1c_result
ORDER BY
    diabetes_role,
    CASE eml.a1c_result
        WHEN 'Not Tested' THEN 1
        WHEN 'Norm'       THEN 2
        WHEN '>7'         THEN 3
        WHEN '>8'         THEN 4
        ELSE 5
    END;

/*
================================================================================
Key takeaways from Primary vs. Secondary/Tertiary Diabetes by HbA1c result:
Separating diabetes role with a CTE shows 2 different stories.
- Secondary/Tertiary Only is over 3x bigger (29,267 encounters vs. 8,757 for Primary Diabetes),
-- so looking only at primary diagnosis misses a huge chunk of diabetes-related stays.
-- The "Not Tested" spike is concentrated in Primary Diabetes: 14.56% readmitted (6,001 stays),
-- Way higher than Primary >8 (8.56%) and higher than Secondary/Tertiary Not Tested (10.53%).
-- In Secondary/Tertiary Only, readmission rates stay fairly tight across all A1c buckets (~9.26% to 10.53%).
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 4 (Inspired by Rubin et al., 2023 & Strack et al., 2014)
When we add average length of stay (LOS) and diagnosis count to the HbA1c
breakdown, how do Primary Diabetes and Secondary/Tertiary Only compare?
--------------------------------------------------------------------------------
*/
WITH encounter_diabetes_role AS (
    SELECT
        encounter_id,
        MAX(CASE WHEN diagnosis_rank = 1 AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_primary_dm,
        MAX(CASE WHEN diagnosis_rank IN (2, 3) AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_secondary_dm
    FROM ENCOUNTER_DIAGNOSES
    GROUP BY encounter_id
)
SELECT
    CASE
        WHEN edr.has_primary_dm = 1 THEN 'Primary Diabetes'
        WHEN edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1 THEN 'Secondary/Tertiary Only'
        ELSE 'Other / None'
    END AS diabetes_role,
    eml.a1c_result,
    COUNT(*) AS total_encounters,
    ROUND(AVG(e.readmitted_30d_flag) * 100, 2) AS readmit_30d_pct,
    ROUND(AVG(e.time_in_hospital), 2),
    ROUND(AVG(e.number_diagnoses), 2)
FROM ENCOUNTERS e
INNER JOIN ENCOUNTER_MEDS_LABS eml
    ON e.encounter_id = eml.encounter_id
LEFT JOIN encounter_diabetes_role edr
    ON e.encounter_id = edr.encounter_id
WHERE
    edr.has_primary_dm = 1
    OR (edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1)
GROUP BY
    diabetes_role,
    eml.a1c_result
ORDER BY
    diabetes_role,
    CASE eml.a1c_result
        WHEN 'Not Tested' THEN 1
        WHEN 'Norm'       THEN 2
        WHEN '>7'         THEN 3
        WHEN '>8'         THEN 4
        ELSE 5
    END;

/*
================================================================================
Key takeaways:
Adding length of stay (LOS) and diagnosis count reinforces that Primary vs. Secondary/Tertiary
behave differently—and complicates the "Not Tested" story.

- LOS is mostly higher in Primary Diabetes (e.g., for Not Tested: 4.31 vs. 3.69 days & for >7: 5.28 vs. 4.33 days),
  though Primary >8 dips slightly below Secondary/Tertiary (4.26 vs. 4.47).
- For Not Tested, avg diagnosis count is pretty close across groups (6.93 vs. 6.25),
  so complexity alone doesn't fully explain the 14.56% readmission spike.
- Primary >8 has the lowest avg diagnoses (6.00) and lowest readmission rate (8.56%),
  which is a good reminder not to assume "higher A1c = automatic higher 30-day readmission"
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 5 (Inspired by Karunakaran et al., 2024)
In Karunakaran et al. (2024), inpatient medication changes and insulin
adjustments were key factors tied to early post-discharge readmission risk.
How do 30-day readmission rates compare across medication change and insulin
regimen status for both diabetes roles?
--------------------------------------------------------------------------------
*/
WITH encounter_diabetes_role AS (
    SELECT
        encounter_id,
        MAX(CASE WHEN diagnosis_rank = 1 AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_primary_dm,
        MAX(CASE WHEN diagnosis_rank IN (2, 3) AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_secondary_dm
    FROM ENCOUNTER_DIAGNOSES
    GROUP BY encounter_id
)
SELECT
    CASE
        WHEN edr.has_primary_dm = 1 THEN 'Primary Diabetes'
        WHEN edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1 THEN 'Secondary/Tertiary Only'
        ELSE 'Other / None'
    END AS diabetes_role,
    eml.med_changed,
    eml.insulin_regimen,
    COUNT(*) AS total_encounters,
    ROUND(AVG(e.readmitted_30d_flag) * 100, 2) AS readmit_30d_pct,
    ROUND(AVG(e.time_in_hospital), 2) AS avg_los_days
FROM ENCOUNTERS e
INNER JOIN ENCOUNTER_MEDS_LABS eml
    ON e.encounter_id = eml.encounter_id
LEFT JOIN encounter_diabetes_role edr
    ON e.encounter_id = edr.encounter_id
WHERE
    edr.has_primary_dm = 1
    OR (edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1)
GROUP BY
    diabetes_role,
    eml.med_changed,
    eml.insulin_regimen
ORDER BY
    diabetes_role,
    readmit_30d_pct DESC,
    total_encounters DESC;

/*
================================================================================
Key takeaways:
- Insulin titration direction tracks readmission risk better than med_changed alone.
- Highest rates are active changes + insulin 'Down' (14.51% Primary; 14.00% Secondary/Tertiary).
- med_changed = 1 isn't always higher than 0, especially in Secondary/Tertiary stays.
- Hypothesis: 'Down' titration may flag brittle control or hypoglycemia risk.
================================================================================
*/


/*
--------------------------------------------------------------------------------
Query 6 (Inspired by ADA Standards of Care, 2026)
In the ADA (2026) Standards of Care, structured discharge planning and care
transitions are central to lowering early readmissions. Which discharge
dispositions carry the highest 30-day readmission rates for Primary vs.
Secondary/Tertiary diabetes stays?
--------------------------------------------------------------------------------
*/
WITH encounter_diabetes_role AS (
    SELECT
        encounter_id,
        MAX(CASE WHEN diagnosis_rank = 1 AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_primary_dm,
        MAX(CASE WHEN diagnosis_rank IN (2, 3) AND diagnosis_category = 'Diabetes' THEN 1 ELSE 0 END) AS has_secondary_dm
    FROM ENCOUNTER_DIAGNOSES
    GROUP BY encounter_id
)
SELECT
    CASE
        WHEN edr.has_primary_dm = 1 THEN 'Primary Diabetes'
        WHEN edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1 THEN 'Secondary/Tertiary Only'
    END AS diabetes_role,
    dd.description AS discharge_disposition,
    COUNT(*) AS total_encounters,
    ROUND(AVG(e.readmitted_30d_flag) * 100, 2) AS readmit_30d_pct,
    ROUND(AVG(e.time_in_hospital), 2) AS avg_los_days
FROM ENCOUNTERS e
INNER JOIN DISCHARGE_DISPOSITIONS dd
    ON e.discharge_disposition_id = dd.discharge_disposition_id
INNER JOIN encounter_diabetes_role edr
    ON e.encounter_id = edr.encounter_id
WHERE
    edr.has_primary_dm = 1
    OR (edr.has_primary_dm = 0 AND edr.has_secondary_dm = 1)
GROUP BY
    diabetes_role,
    dd.description
HAVING COUNT(*) >= 50
ORDER BY
    diabetes_role,
    readmit_30d_pct DESC;

/*
================================================================================
Key takeaways:
- Patients sent to rehab or another inpatient facility get readmitted the most
  (about 1 in 4 to 1 in 3 come back within 30 days), way more than people going
  home (~8% to 11%) or leaving against medical advice (~13% to 15%).
- It doesn't mean rehab itself is bad—people transferred there are usually sicker
  or more fragile to begin with, and moving between care teams adds extra risk.
- Primary vs. Secondary/Tertiary diabetes: the top risky places
  are the same in both groups, but Primary Diabetes still has higher readmission rates.

- Note: "Expired" shows 0% because patients who passed away can't be readmitted
================================================================================
*/
    
    
    
    
    
    
    
