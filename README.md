# Diabetes Inpatient Length-of-Stay Analysis

## Project Objective
This project looks at how long patients with diabetes stay in the hospital (`time_in_hospital`) using U.S. hospital visit data (UCI Diabetes). Right now, the focus is on **linear regression (OLS)** and checking whether a straight-line model actually fits, with **30-day readmission models (logistic regression)** saved for a future phase.

The goals are to:
- Design and build a normalized SQL database (including an ERD, physical model, and ADR)
- Pull a clean encounter-level dataset from those tables
- Explore the data and note repeat-patient visits (37,664 stays across 30,909 patients)
- Fit linear regression models for length of stay (starting with in-stay factors, then checking how discharge location shifts results)
- Check model assumptions and outliers, and share clear clinical/operational takeaways
- *(Future phase)* Test logistic regression for 30-day readmissions

## Tools
- SQL (MySQL / ERD & physical schema)
- Python
- Pandas & Statsmodels
- GitHub

## Documentation

- [Architecture Decision Record (Database & Clinical Design Rationale)](docs/architecture_decisions.md)


## Clinical Literature & EDA Questions

Before writing my SQL queries, I reviewed clinical research on diabetes and hospital readmissions to help choose which variables to test first—starting with **length of stay (`time_in_hospital`)** in Phase 1 and keeping **30-day readmissions** for Phase 2.
* **HbA1c Testing & Main Reason for the Visit (Strack et al., 2014)**
  * **Citation:** Strack, B., DeShazo, J. P., Gennings, C., Olmo, J. L., Ventura, S., Cios, K. J., & Clore, J. N. (2014). Impact of HbA1c measurement on hospital readmission rates: Analysis of 70,000 clinical database patient records. BioMed Research International, 2014, 781670. https://doi.org/10.1155/2014/781670
  * **What this means for my analysis:** This study used the same underlying dataset. Outside the ICU, HbA1c ordering varies by why the patient is admitted, so it helps me check whether testing status (`a1c_result`) tracks with longer or shorter stays alongside clinical complexity. Checking HbA1c helps clinicians see the bigger picture of blood sugar control rather than just a single spot check.

* **Diabetes as the Main Diagnosis vs. Something on the Side (Rubin et al., 2023)**
  * **Citation:** Rubin, D. J., Gogineni, P., Deak, A., Oghenemaro, O., & Zhao, H. (2023). Hospital readmission risk and risk factors of people with a primary or secondary discharge diagnosis of diabetes. Journal of Clinical Medicine, 12(4), 1274. https://doi.org/10.3390/jcm12041274
  * **What this means for my analysis:** Primary diabetes admissions and secondary/tertiary stays behave differently, which backs up comparing `diabetes_role` (`Primary Diabetes` vs. `Secondary/Tertiary Only`) and `number_diagnoses` in my length-of-stay models. Length of stay, other health conditions, and outpatient follow-up matter across the board, and having diabetes specialists involved can make a big difference when diabetes is front and center. 

* **Medication Changes & Going Home Safely (Karunakaran et al. / Readmissions Review, 2024)**
  * **Citation:** Karunakaran, A., Zhao, H., & Rubin, D. J. (2018) & Hurtado, M. D., et al. (2019), as synthesized in A systematic review of recent studies on hospital readmissions (2024), Cureus / PMC11416148.
  * **What this means for my analysis:** Changing or starting insulin and dealing with high blood sugars during a hospital stay can make going home tricky—especially in the first couple of weeks after discharge. If a patient leaves with a brand-new or adjusted medication plan and isn't clear on how to manage it, that's a classic window for trouble. Therefore, `insulin_regimen` and `med_changed` are key inpatient management predictors to test against length of stay (and revisit for readmissions later).

* **Discharge Planning & Care Transitions (American Diabetes Association, 2026)**
  * **Citation:** American Diabetes Association (ADA). (2026). 16. Diabetes Care in the Hospital: Standards of Care in Diabetes—2026. Diabetes Care, 49(Supplement_1), S339–S360.
  * **What this means for my analysis:** Leaving the hospital is a high-risk handoff. Making sure medication lists match up, sharing clear info with outpatient providers, setting up timely follow-ups, and teaching patients what warning signs to watch for all help keep people from bouncing back to the hospital. Discharge destinations reflect care complexity and handoff needs, which is why I keep `disposition_group` out of Model A and test it as a sensitivity check in Model B.
