/* =====================================================================
   14_duration_quality_check.sql
   Purpose : Distribution of trial duration (months) and stay rate by duration group.
   History : the first run of this script showed trials "lasting" up to 1,237 months (about 103 years).
             That was the sign of a column swap in the load, found and fixed with script 15
             (duration and number of facilities had been exchanged by BULK INSERT).
             After the fix, durations range from 0 to 287 months and 'actual_duration' is trustworthy.
   Use     : run each block separately after loading and compare with the duration bands in the dashboard.
   ===================================================================== */
USE AACT_Funnel;
GO

/* A: durations at the other end (the dark strip at the left edge of the scatter) */
SELECT COUNT(*) AS trials_under_1_month FROM dbo.vw_trial_dashboard WHERE actual_duration < 1;
SELECT TOP (10) nct_id, actual_duration, start_year, started
FROM dbo.vw_trial_dashboard WHERE actual_duration IS NOT NULL ORDER BY actual_duration ASC;
GO

/* B: retention by duration group, separating the implausible durations */
WITH g AS (
    SELECT nct_id, started, completed, admin_dropped, retention_excl_admin,
           CASE WHEN actual_duration IS NULL THEN N'5 Unknown'
                WHEN actual_duration < 12     THEN N'1 Under 12 months'
                WHEN actual_duration < 24     THEN N'2 12 to 23 months'
                WHEN actual_duration <= 120   THEN N'3 24 to 120 months'
                ELSE                               N'4 Over 120 months (date unreliable)' END AS grp
    FROM dbo.vw_trial_dashboard
),
med AS (
    SELECT DISTINCT grp, PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY retention_excl_admin) OVER (PARTITION BY grp) AS median_retention
    FROM g
)
SELECT g.grp, COUNT(*) AS trials, SUM(g.started) AS participants_started,
       CAST(100.0 * SUM(g.completed) / NULLIF(SUM(g.started) - SUM(g.admin_dropped), 0) AS DECIMAL(6,2)) AS pooled_retention_pct,
       CAST(100.0 * MAX(m.median_retention) AS DECIMAL(6,2)) AS trial_median_pct
FROM g JOIN med m ON m.grp = g.grp
GROUP BY g.grp
ORDER BY g.grp;
GO
