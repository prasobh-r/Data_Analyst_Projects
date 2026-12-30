# 01_Raw_Data

**This folder is intentionally empty in the repository.** The raw data is about 3.1 GB (15 files; the full export is about 16 GB), it is public, and GitHub does not accept files this large.

## How to get the data
1. Go to https://aact.ctti-clinicaltrials.org/ (AACT, Aggregate Analysis of ClinicalTrials.gov, maintained by CTTI) and download the flat-file export. This project used the snapshot **2026-11-17**.
2. Unzip it and copy only these 15 tables into this folder (pipe-delimited `.txt` files): `baseline_counts`, `browse_conditions`, `calculated_values`, `conditions`, `countries`, `design_group_interventions`, `design_groups`, `designs`, `drop_withdrawals`, `eligibilities`, `interventions`, `milestones`, `participant_flows`, `result_groups`, `studies`.
3. Notebook 01 checks that the files match the AACT data dictionary (`06_Documentation/01_file_profile.csv`).

A newer snapshot will give slightly different numbers.
