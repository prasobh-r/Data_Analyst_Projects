/* =====================================================================
   03_load_typed_tables.sql
   Purpose : Convert staging text into typed tables. Conversions are strict (CONVERT): a bad value stops the script
             with an error instead of being silently turned into NULL. Everything runs in one transaction.
   ===================================================================== */
USE AACT_Funnel;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DELETE FROM dbo.fact_dropout_reason;
DELETE FROM dbo.fact_group_flow;
DELETE FROM dbo.dim_trial;
DELETE FROM dbo.dim_reason_mapping;
DELETE FROM dbo.dim_reason_category;

INSERT dbo.dim_reason_category (reason_category, reason_group, sort_order)
SELECT reason_category, reason_group, CONVERT(TINYINT, sort_order)
FROM stg.dim_reason_category;

INSERT dbo.dim_reason_mapping (reason_clean, reason_category, review_status, suggested_category, raw_reason_rows, reason_group)
SELECT reason_clean, reason_category, review_status, suggested_category, CONVERT(INT, [rows]), reason_group
FROM stg.dim_reason_mapping;

INSERT dbo.dim_trial (nct_id, overall_status, start_year, enrollment_num, match_source, has_type1_condition, units_flag,
                      actual_duration, number_of_facilities, has_single_facility, has_us_facility, gender,
                      adult, child, older_adult, healthy_volunteers, n_countries, is_multinational,
                      phase_label, sponsor_class, sponsor_group, duration_band, enrollment_band, age_group)
SELECT nct_id, overall_status, CONVERT(SMALLINT, start_year), CONVERT(INT, enrollment_num), match_source,
       CONVERT(BIT, has_type1_condition), CONVERT(BIT, units_flag),
       CONVERT(DECIMAL(8,2), actual_duration), CONVERT(INT, number_of_facilities),
       CONVERT(BIT, has_single_facility), CONVERT(BIT, has_us_facility), gender,
       CONVERT(BIT, adult), CONVERT(BIT, child), CONVERT(BIT, older_adult), CONVERT(BIT, healthy_volunteers),
       CONVERT(INT, n_countries), CONVERT(BIT, is_multinational),
       phase_label, sponsor_class, sponsor_group, duration_band, enrollment_band, age_group
FROM stg.dim_trial;

INSERT dbo.fact_group_flow (nct_id, group_id, group_title, arm_type_guess, started, completed, dropped,
                            retention, reason_total, reason_status, reason_reported)
SELECT nct_id, CONVERT(BIGINT, group_id), group_title, arm_type_guess,
       CONVERT(INT, started), CONVERT(INT, completed), CONVERT(INT, dropped),
       CONVERT(DECIMAL(9,6), retention), CONVERT(INT, reason_total), reason_status, CONVERT(BIT, reason_reported)
FROM stg.fact_group_flow;

INSERT dbo.fact_dropout_reason (nct_id, group_id, reason_clean, reason_category, reason_group, participants, source)
SELECT nct_id, CONVERT(BIGINT, group_id), reason_clean, reason_category, reason_group, CONVERT(INT, participants), source
FROM stg.fact_dropout_reason;

COMMIT TRANSACTION;
GO

SELECT 'dim_reason_category' AS table_name, COUNT(*) AS row_count FROM dbo.dim_reason_category
UNION ALL SELECT 'dim_reason_mapping',  COUNT(*) FROM dbo.dim_reason_mapping
UNION ALL SELECT 'dim_trial',           COUNT(*) FROM dbo.dim_trial
UNION ALL SELECT 'fact_group_flow',     COUNT(*) FROM dbo.fact_group_flow
UNION ALL SELECT 'fact_dropout_reason', COUNT(*) FROM dbo.fact_dropout_reason;
GO
