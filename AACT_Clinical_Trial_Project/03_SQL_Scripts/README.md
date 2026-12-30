# 03_SQL_Scripts

Run the scripts in numeric order in SQL Server Management Studio. Script 02 needs the folder path of the CSV files: edit `@folder` (the SQL Server service account must be able to read that folder). Scripts 06, 07, 09, 14 and 15 are analysis or check scripts: run each query block separately.

| Script | Purpose |
|---|---|
| `01_create_database_and_tables.sql` | Create database AACT_Funnel with staging (text) and typed tables. |
| `02_load_csv_to_staging.sql` | Load the five CSV files from notebook 04 into staging (edit `@folder`). |
| `03_load_typed_tables.sql` | Convert staging text into typed tables (strict conversion, one transaction). |
| `04_data_quality_checks.sql` | 11 data-quality checks; every line must show violations = 0 or actual = expected. |
| `05_views.sql` | Reporting views (pooled and median retention, reason shares, small-segment flag). |
| `06_sensitivity_and_concentration.sql` | How robust are the first results? Influence of the largest trials. |
| `07_outliers_and_administrative_dropouts.sql` | Unusual large trials and how much of the "drop-out" is administrative (study or sponsor decision). |
| `08_primary_population_and_adjusted_retention.sql` | Define the primary analysis population and the primary retention metric. |
| `09_low_retention_outliers.sql` | Find the few trials with very low retention and the reasons behind them. |
| `10_final_primary_population_and_views.sql` | Finalise the primary population (1,454 trials) and its views. |
| `11_powerbi_views.sql` | Views read by Power BI (primary population only). |
| `12_powerbi_extras.sql` | Extra views: exclusions waterfall, sensitivity scenarios, placebo vs active, duration. |
| `13_flow_links.sql` | Optional: source/target table for a Sankey (not used in the final dashboard). |
| `14_duration_quality_check.sql` | Duration distribution check; its first run exposed the column swap fixed with script 15. |
| `15_verify_dim_trial_alignment.sql` | Verify that duration and number of facilities are not swapped after loading. |
