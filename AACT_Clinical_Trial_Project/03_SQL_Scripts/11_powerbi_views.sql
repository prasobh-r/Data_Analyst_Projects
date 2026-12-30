/* =====================================================================
   11_powerbi_views.sql
   Purpose : Views for Power BI. All of them contain the PRIMARY POPULATION only (1,454 trials), so no filtering
             is needed inside Power BI and every visual uses the same population.
   Tables in Power BI:  vw_trial_dashboard  (one row per trial)
                        vw_group_flow_primary (one row per trial x group)
                        vw_dropout_reason_primary (one row per trial x group x reason)
                        dim_reason_category (13 rows)
   ===================================================================== */
USE AACT_Funnel;
GO

CREATE OR ALTER VIEW dbo.vw_trial_dashboard AS
SELECT p.nct_id, p.phase_label, p.sponsor_group, p.duration_band, COALESCE(p.enrollment_band, N'Unknown') AS enrollment_band,
       p.age_group, p.start_year, p.has_type1_condition,
       p.group_count, p.started, p.completed, p.dropped, p.admin_dropped,
       CAST(p.completed AS FLOAT) / NULLIF(p.started, 0)                    AS retention_crude,
       CAST(p.retention_excl_admin AS FLOAT)                                AS retention_excl_admin,
       d.overall_status, d.n_countries, d.is_multinational, d.match_source,
       CASE p.phase_label WHEN N'Early Phase 1' THEN 1 WHEN N'Phase 1' THEN 2 WHEN N'Phase 1/2' THEN 3 WHEN N'Phase 2' THEN 4
                          WHEN N'Phase 2/3' THEN 5 WHEN N'Phase 3' THEN 6 WHEN N'Phase 4' THEN 7 ELSE 8 END AS phase_sort,
       CASE p.duration_band WHEN N'<3 months' THEN 1 WHEN N'3-5 months' THEN 2 WHEN N'6-11 months' THEN 3
                            WHEN N'12-23 months' THEN 4 WHEN N'24+ months' THEN 5 ELSE 6 END                  AS duration_sort,
       CASE COALESCE(p.enrollment_band, N'Unknown') WHEN N'<100' THEN 1 WHEN N'100-299' THEN 2 WHEN N'300-999' THEN 3
                            WHEN N'1000+' THEN 4 ELSE 5 END                                                   AS enrollment_sort
FROM dbo.vw_trial_primary_population p
JOIN dbo.dim_trial d ON d.nct_id = p.nct_id;
GO

CREATE OR ALTER VIEW dbo.vw_group_flow_primary AS
SELECT g.nct_id, g.group_id, g.group_title,
       CASE WHEN g.group_title LIKE N'%placebo%'
             AND (g.group_title LIKE N'% and %' OR g.group_title LIKE N'%+%' OR g.group_title LIKE N'% plus %'
                  OR g.group_title LIKE N'% with %' OR g.group_title LIKE N'%/%' OR g.group_title LIKE N'%&%')
            THEN N'mixed_with_placebo' ELSE g.arm_type_guess END AS arm_type,
       g.started, g.completed, g.dropped, COALESCE(a.admin_dropped, 0) AS admin_dropped,
       g.reason_status, g.reason_reported
FROM dbo.fact_group_flow g
JOIN dbo.vw_trial_primary_population p ON p.nct_id = g.nct_id
LEFT JOIN (
    SELECT nct_id, group_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id, group_id
) a ON a.nct_id = g.nct_id AND a.group_id = g.group_id;
GO

CREATE OR ALTER VIEW dbo.vw_dropout_reason_primary AS
SELECT f.reason_row_id, f.nct_id, f.group_id, f.reason_clean, f.reason_category, f.reason_group, f.participants, f.source
FROM dbo.fact_dropout_reason f
JOIN dbo.vw_trial_primary_population p ON p.nct_id = f.nct_id;
GO

/* Checks: 1454 trials, 4021 groups minus excluded groups, reasons add up to dropped */
SELECT (SELECT COUNT(*) FROM dbo.vw_trial_dashboard)        AS trials,
       (SELECT COUNT(*) FROM dbo.vw_group_flow_primary)     AS groups_in_primary,
       (SELECT SUM(started) FROM dbo.vw_group_flow_primary) AS started,
       (SELECT SUM(participants) FROM dbo.vw_dropout_reason_primary) AS reason_participants,
       (SELECT SUM(dropped) FROM dbo.vw_group_flow_primary) AS dropped;
GO
