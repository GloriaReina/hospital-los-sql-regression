# Hospital Readmission Analysis

## Project Objective

This project analyzes hospital readmission patterns using healthcare data from U.S. hospitals.

The goals are to:

- Design a normalized SQL database
- Perform exploratory data analysis
- Build predictive models using Python
- Create visualizations and dashboards
- Identify factors associated with hospital readmissions

## Tools

- SQL
- Python
- Pandas
- Scikit-Learn
- Tableau (or Power BI)
- GitHub

## Documentation

- [Architecture Decision Record (Database & Clinical Design Rationale)](docs/architecture_decisions.md)


## Clinical Literature & EDA Questions

Before writing my exploratory SQL queries, I reviewed clinical research on diabetes and hospital readmissions to help decide which variables and comparisons to test first in `vw_encounter_analytics`.

* **HbA1c Testing & Main Reason for the Visit (Strack et al., 2014)**
  * **Citation:** Strack, B., DeShazo, J. P., Gennings, C., Olmo, J. L., Ventura, S., Cios, K. J., & Clore, J. N. (2014). Impact of HbA1c measurement on hospital readmission rates: Analysis of 70,000 clinical database patient records. BioMed Research International, 2014, 781670. https://doi.org/10.1155/2014/781670
  * **What this means for my analysis:** This study actually used the same underlying hospital dataset I'm working with. Outside the ICU, diabetes care in the hospital doesn't always follow a strict routine, and whether checking an HbA1c connects to fewer 30-day readmissions depends heavily on why the patient came in (their main diagnosis). Checking HbA1c helps clinicians see the bigger picture of blood sugar control rather than just a single spot check.

* **Diabetes as the Main Diagnosis vs. Something on the Side (Rubin et al., 2023)**
  * **Citation:** Rubin, D. J., Gogineni, P., Deak, A., Oghenemaro, O., & Zhao, H. (2023). Hospital readmission risk and risk factors of people with a primary or secondary discharge diagnosis of diabetes. Journal of Clinical Medicine, 12(4), 1274. https://doi.org/10.3390/jcm12041274
  * **What this means for my analysis:** When someone is admitted primarily for diabetes, their readmission risk and blood sugar challenges look different than when diabetes is listed as a secondary condition while they were treated for something else. Length of stay, other health conditions, and outpatient follow-up matter across the board, and having diabetes specialists involved can make a big difference when diabetes is front and center.

* **Medication Changes & Going Home Safely (Karunakaran et al. / Readmissions Review, 2024)**
  * **Citation:** Karunakaran, A., Zhao, H., & Rubin, D. J. (2018) & Hurtado, M. D., et al. (2019), as synthesized in A systematic review of recent studies on hospital readmissions (2024), Cureus / PMC11416148.
  * **What this means for my analysis:** Changing or starting insulin and dealing with high blood sugars during a hospital stay can make going home tricky—especially in the first couple of weeks after discharge. If a patient leaves with a brand-new or adjusted medication plan and isn't clear on how to manage it, that's a classic window for trouble.

* **Discharge Planning & Care Transitions (American Diabetes Association, 2026)**
  * **Citation:** American Diabetes Association (ADA). (2026). 16. Diabetes Care in the Hospital: Standards of Care in Diabetes—2026. Diabetes Care, 49(Supplement_1), S339–S360.
  * **What this means for my analysis:** Leaving the hospital is a high-risk handoff. Making sure medication lists match up, sharing clear info with outpatient providers, setting up timely follow-ups, and teaching patients what warning signs to watch for all help keep people from bouncing back to the hospital.