# 02_Processed_Data

Only the `final/` folder is part of the repository: the five clean tables written by notebook 04 and loaded into SQL Server by `03_SQL_Scripts/02_load_csv_to_staging.sql`. All other intermediate files created by notebooks 01 to 03 are not uploaded.

| File | Rows | What it holds |
|---|---|---|
| `final/dim_reason_category.csv` | 13 | The 13 reason categories and the 5 reason groups they belong to. |
| `final/dim_reason_mapping.csv` | 782 | Every distinct free-text drop-out reason label (782) with its reviewed category. |
| `final/dim_trial.csv` | 1,493 | One row per analysed trial: phase, sponsor, enrollment, duration, bands, flags. |
| `final/fact_group_flow.csv` | 4,021 | One row per trial group (the grain of the funnel): started, completed, dropped. |
| `final/fact_dropout_reason.csv` | 10,048 | One row per group and reason: how many participants left for that reason. |

## Columns

**dim_reason_category**: `reason_category`, `reason_group`, `sort_order`

**dim_reason_mapping**: `reason_clean`, `reason_category`, `review_status`, `suggested_category`, `rows`, `reason_group`

**dim_trial**: `nct_id`, `overall_status`, `start_year`, `enrollment_num`, `match_source`, `has_type1_condition`, `units_flag`, `actual_duration`, `number_of_facilities`, `has_single_facility`, `has_us_facility`, `gender`, `adult`, `child`, `older_adult`, `healthy_volunteers`, `n_countries`, `is_multinational`, `phase_label`, `sponsor_class`, `sponsor_group`, `duration_band`, `enrollment_band`, `age_group`

**fact_group_flow**: `nct_id`, `group_id`, `group_title`, `arm_type_guess`, `started`, `completed`, `dropped`, `retention`, `reason_total`, `reason_status`, `reason_reported`

**fact_dropout_reason**: `nct_id`, `group_id`, `reason_clean`, `reason_category`, `reason_group`, `participants`, `source`

Note: the column order of these files matters. SQL Server's `BULK INSERT` maps columns by position, not by name (see the data-quality note in the main README).
