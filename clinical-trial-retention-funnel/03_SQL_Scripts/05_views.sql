/* =====================================================================
   05_views.sql
   Purpose : Reporting views used by the analysis queries and by Power BI.
   Reporting rules (see README):
     - retention is reported pooled (sum completed / sum started) AND as the median of group retention
     - shares of reasons are reported by participants AND by trials; participant shares are driven by a few very large trials
     - segments with fewer than 30 trials are flagged (small_segment = 1) and should not be interpreted
   ===================================================================== */
USE AACT_Funnel;
GO
CREATE OR ALTER VIEW dbo.vw_group_flow AS
SELECT g.nct_id, g.group_id, g.group_title, g.arm_type_guess,
       g.started, g.completed, g.dropped, g.retention, g.reason_reported,
       t.phase_label, t.sponsor_group, t.sponsor_class, t.duration_band, t.enrollment_band,
       t.age_group, t.gender, t.start_year, t.is_multinational,
       t.has_type1_condition, t.units_flag, t.match_source
FROM dbo.fact_group_flow g
JOIN dbo.dim_trial t ON t.nct_id = g.nct_id;
GO

CREATE OR ALTER VIEW dbo.vw_trial_funnel AS
SELECT t.nct_id, t.phase_label, t.sponsor_group, t.duration_band, t.enrollment_band, t.age_group,
       t.start_year, t.has_type1_condition, t.units_flag,
       COUNT(*)                AS group_count,
       SUM(g.started)          AS started,
       SUM(g.completed)        AS completed,
       SUM(g.dropped)          AS dropped,
       CAST(SUM(g.completed) AS DECIMAL(18,6)) / NULLIF(SUM(g.started), 0) AS retention
FROM dbo.fact_group_flow g
JOIN dbo.dim_trial t ON t.nct_id = g.nct_id
GROUP BY t.nct_id, t.phase_label, t.sponsor_group, t.duration_band, t.enrollment_band, t.age_group,
         t.start_year, t.has_type1_condition, t.units_flag;
GO

CREATE OR ALTER VIEW dbo.vw_funnel_overall AS
SELECT COUNT(DISTINCT nct_id)  AS trials,
       COUNT(*)                AS group_count,
       SUM(started)            AS started,
       SUM(completed)          AS completed,
       SUM(dropped)            AS dropped,
       CAST(100.0 * SUM(completed) / NULLIF(SUM(started), 0) AS DECIMAL(6,2)) AS pooled_retention_pct
FROM dbo.fact_group_flow;
GO

CREATE OR ALTER VIEW dbo.vw_retention_by_segment AS
WITH seg AS (
    SELECT N'Phase' AS segment_type, phase_label AS segment_value, nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Sponsor group',           sponsor_group,   nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Trial duration',          duration_band,   nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Enrollment size',         COALESCE(enrollment_band, N'Unknown'), nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Arm type (title heuristic)', arm_type_guess, nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Age group',               age_group,       nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
    UNION ALL SELECT N'Countries',
                     CASE WHEN is_multinational = 1 THEN N'Multinational'
                          WHEN is_multinational = 0 THEN N'Single country' ELSE N'Unknown' END,
                     nct_id, group_id, started, completed, retention FROM dbo.vw_group_flow
),
agg AS (
    SELECT segment_type, segment_value,
           COUNT(DISTINCT nct_id) AS trials, COUNT(*) AS group_count,
           SUM(started) AS started, SUM(completed) AS completed
    FROM seg GROUP BY segment_type, segment_value
),
med AS (
    SELECT DISTINCT segment_type, segment_value,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY retention)
               OVER (PARTITION BY segment_type, segment_value) AS median_group_retention
    FROM seg
)
SELECT a.segment_type, a.segment_value, a.trials, a.group_count, a.started, a.completed,
       CAST(100.0 * a.completed / NULLIF(a.started, 0) AS DECIMAL(6,2)) AS pooled_retention_pct,
       CAST(100.0 * m.median_group_retention AS DECIMAL(6,2))           AS median_group_retention_pct,
       CASE WHEN a.trials < 30 THEN 1 ELSE 0 END                        AS small_segment
FROM agg a
JOIN med m ON m.segment_type = a.segment_type AND m.segment_value = a.segment_value;
GO

CREATE OR ALTER VIEW dbo.vw_reason_summary AS
WITH tot AS (SELECT COUNT(*) AS trials_total FROM dbo.dim_trial),
     dropped_all AS (SELECT SUM(CONVERT(BIGINT, participants)) AS p FROM dbo.fact_dropout_reason),
     dropped_rep AS (SELECT SUM(CONVERT(BIGINT, participants)) AS p FROM dbo.fact_dropout_reason
                     WHERE reason_category <> N'Reason not reported')
SELECT c.sort_order, c.reason_group, c.reason_category,
       COUNT(DISTINCT CASE WHEN f.nct_id IS NOT NULL THEN CONCAT(f.nct_id, N'|', f.group_id) END) AS groups_with_reason,
       COUNT(DISTINCT f.nct_id)                           AS trials_with_reason,
       COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0)  AS participants,
       CAST(100.0 * COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0) / a.p AS DECIMAL(6,2)) AS pct_of_all_dropped_participants,
       CASE WHEN c.reason_category <> N'Reason not reported'
            THEN CAST(100.0 * COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0) / r.p AS DECIMAL(6,2)) END AS pct_of_participants_with_reason,
       CAST(100.0 * COUNT(DISTINCT f.nct_id) / t.trials_total AS DECIMAL(6,2))               AS pct_of_trials
FROM dbo.dim_reason_category c
LEFT JOIN dbo.fact_dropout_reason f ON f.reason_category = c.reason_category
CROSS JOIN tot t
CROSS JOIN dropped_all a
CROSS JOIN dropped_rep r
GROUP BY c.sort_order, c.reason_group, c.reason_category, a.p, r.p, t.trials_total;
GO

/* Quick look */
SELECT * FROM dbo.vw_funnel_overall;
SELECT * FROM dbo.vw_reason_summary ORDER BY sort_order;
SELECT * FROM dbo.vw_retention_by_segment ORDER BY segment_type, segment_value;
GO
