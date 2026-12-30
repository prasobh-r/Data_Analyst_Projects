/* =====================================================================
   12_powerbi_extras.sql
   Purpose : Extra views for the final dashboard (robustness page, trial explorer, scatter plot).
   Adds/extends (all for the PRIMARY POPULATION unless stated):
     vw_trial_dashboard          + actual_duration, enrollment_num, trial_url
     vw_population_waterfall     population exclusions (signed values, for a waterfall chart)
     vw_sensitivity_scenarios    headline retention under alternative choices
     vw_arm_comparison_trials    placebo vs active retention inside the same trial
   Run the blocks one after the other. Expected checks are printed at the end.
   ===================================================================== */
USE AACT_Funnel;
GO

CREATE OR ALTER VIEW dbo.vw_trial_dashboard AS
SELECT p.nct_id,
       N'https://clinicaltrials.gov/study/' + p.nct_id AS trial_url,
       p.phase_label, p.sponsor_group, p.duration_band, COALESCE(p.enrollment_band, N'Unknown') AS enrollment_band,
       p.age_group, p.start_year, p.has_type1_condition,
       p.group_count, p.started, p.completed, p.dropped, p.admin_dropped,
       CAST(p.completed AS FLOAT) / NULLIF(p.started, 0) AS retention_crude,
       CAST(p.retention_excl_admin AS FLOAT)             AS retention_excl_admin,
       d.actual_duration, d.enrollment_num,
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

CREATE OR ALTER VIEW dbo.vw_population_waterfall AS
SELECT 1 AS step_order, N'Trials with participant-flow data' AS step, COUNT(*) AS trials, SUM(started) AS participants
FROM dbo.vw_trial_primary
UNION ALL SELECT 2, N'Flow counted in non-participant units',   -COUNT(*), -SUM(started)
         FROM dbo.vw_trial_primary WHERE units_flag = 1
UNION ALL SELECT 3, N'Administratively terminated',             -COUNT(*), -SUM(started)
         FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 1
UNION ALL SELECT 4, N'Outreach messaging trial (manual)',       -COUNT(*), -SUM(started)
         FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 0 AND manually_excluded = 1;
GO

CREATE OR ALTER VIEW dbo.vw_sensitivity_scenarios AS
WITH p AS (SELECT * FROM dbo.vw_trial_primary_population),
ranked AS (SELECT nct_id, ROW_NUMBER() OVER (ORDER BY started DESC) AS rk FROM p),
s AS (
    SELECT 1 AS sort_order, N'Headline: primary population' AS scenario,
           COUNT(*) AS trials, SUM(started) AS started, SUM(completed) AS completed, SUM(admin_dropped) AS admin_dropped
    FROM p
    UNION ALL SELECT 2, N'Administrative stops counted as drop-outs', COUNT(*), SUM(started), SUM(completed), 0 FROM p
    UNION ALL SELECT 3, N'Without trials that also list type 1 diabetes', COUNT(*), SUM(started), SUM(completed), SUM(admin_dropped)
                FROM p WHERE has_type1_condition = 0
    UNION ALL SELECT 4, N'Only trials started after 2005', COUNT(*), SUM(started), SUM(completed), SUM(admin_dropped)
                FROM p WHERE start_year > 2005
    UNION ALL SELECT 5, N'Without the 5 largest trials', COUNT(*), SUM(p.started), SUM(p.completed), SUM(p.admin_dropped)
                FROM p JOIN ranked r ON r.nct_id = p.nct_id WHERE r.rk > 5
    UNION ALL SELECT 6, N'Without the 10 largest trials', COUNT(*), SUM(p.started), SUM(p.completed), SUM(p.admin_dropped)
                FROM p JOIN ranked r ON r.nct_id = p.nct_id WHERE r.rk > 10
    UNION ALL SELECT 7, N'Without the 20 largest trials', COUNT(*), SUM(p.started), SUM(p.completed), SUM(p.admin_dropped)
                FROM p JOIN ranked r ON r.nct_id = p.nct_id WHERE r.rk > 20
    UNION ALL SELECT 8, N'Without the 50 largest trials', COUNT(*), SUM(p.started), SUM(p.completed), SUM(p.admin_dropped)
                FROM p JOIN ranked r ON r.nct_id = p.nct_id WHERE r.rk > 50
    UNION ALL SELECT 9, N'No exclusions at all (all 1,493 trials, crude)', COUNT(*), SUM(started), SUM(completed), 0
                FROM dbo.vw_trial_primary
)
SELECT sort_order, scenario, trials, started, completed, admin_dropped,
       CAST(100.0 * completed / NULLIF(started - admin_dropped, 0) AS DECIMAL(6,2)) AS retention_pct
FROM s;
GO

CREATE OR ALTER VIEW dbo.vw_arm_comparison_trials AS
WITH admin AS (
    SELECT nct_id, group_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id, group_id
),
g AS (
    SELECT f.nct_id, f.started, f.completed, COALESCE(a.admin_dropped, 0) AS admin_dropped,
           CASE WHEN f.group_title LIKE N'%placebo%'
                 AND (f.group_title LIKE N'% and %' OR f.group_title LIKE N'%+%' OR f.group_title LIKE N'% plus %'
                      OR f.group_title LIKE N'% with %' OR f.group_title LIKE N'%/%' OR f.group_title LIKE N'%&%')
                THEN N'mixed_with_placebo' ELSE f.arm_type_guess END AS arm_strict
    FROM dbo.fact_group_flow f
    JOIN dbo.vw_trial_primary_population p ON p.nct_id = f.nct_id
    LEFT JOIN admin a ON a.nct_id = f.nct_id AND a.group_id = f.group_id
),
arm AS (
    SELECT nct_id,
           SUM(CASE WHEN arm_strict = N'placebo'         THEN started - admin_dropped ELSE 0 END) AS p_den,
           SUM(CASE WHEN arm_strict = N'placebo'         THEN completed               ELSE 0 END) AS p_c,
           SUM(CASE WHEN arm_strict = N'active_or_other' THEN started - admin_dropped ELSE 0 END) AS a_den,
           SUM(CASE WHEN arm_strict = N'active_or_other' THEN completed               ELSE 0 END) AS a_c
    FROM g GROUP BY nct_id
),
x AS (
    SELECT nct_id, p_den AS placebo_participants, a_den AS active_participants,
           CAST(p_c AS FLOAT) / p_den AS placebo_retention,
           CAST(a_c AS FLOAT) / a_den AS active_retention
    FROM arm WHERE p_den > 0 AND a_den > 0
)
SELECT nct_id, placebo_participants, active_participants, placebo_retention, active_retention,
       100.0 * (placebo_retention - active_retention) AS diff_pp,
       CASE WHEN ABS(placebo_retention - active_retention) < 0.000000001 THEN N'Equal'
            WHEN placebo_retention > active_retention THEN N'Placebo higher'
            ELSE N'Active higher' END AS winner
FROM x;
GO

/* Checks (expected: 499 trials with both arm types; waterfall 1493 / -6 / -32 / -1; scenario 1 = 90.29) */
SELECT (SELECT COUNT(*) FROM dbo.vw_arm_comparison_trials) AS arm_trials,
       (SELECT SUM(trials) FROM dbo.vw_population_waterfall) AS waterfall_trials_left,
       (SELECT retention_pct FROM dbo.vw_sensitivity_scenarios WHERE sort_order = 1) AS headline_retention_pct,
       (SELECT COUNT(*) FROM dbo.vw_trial_dashboard) AS dashboard_trials;
SELECT * FROM dbo.vw_sensitivity_scenarios ORDER BY sort_order;
GO
