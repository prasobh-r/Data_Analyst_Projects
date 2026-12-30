# 06_Documentation

| File | What it is |
|---|---|
| `01_file_profile.csv` | Profile of the 15 raw AACT tables used: size, delimiter, columns, rows and agreement with the AACT data dictionary. |
| `01_core_table_definitions.csv` | Data dictionary of the core tables: columns, types, keys and descriptions. |
| `01_cohort_definitions.csv` | Four alternative ways to define the Type 2 diabetes cohort and how much participant-flow data each one covers (the choice is explained in notebook 02). |
| `03_analysis_population_waterfall.csv` | From the 10,861-trial cohort to the 1,493 trials with usable participant flow (counts at every step). The final exclusions (1,493 to 1,454) are on the Robustness page of the dashboard. |
| `03_reason_mapping_reviewed.csv` | The final mapping of 782 free-text drop-out reason labels into 13 categories and 5 groups. |
| `03_reason_mapping_rules.md` | Category definitions and the decision rules used for the mapping. |
| `03_reason_mapping_qa_sample.csv` | The 40-label sample used to check the mapping (20 most used, 20 rare) with notes on judgement calls. |
| `04_data_quality_log.csv` | Checks and totals recorded by notebook 04 (817,867 started, 701,280 completed, 116,587 dropped). |
| `aact_data_dictionary_2026-11-18.csv` | AACT's own data dictionary (public, from https://aact.ctti-clinicaltrials.org/data_dictionary); notebook 01 uses it to check the raw files. |
