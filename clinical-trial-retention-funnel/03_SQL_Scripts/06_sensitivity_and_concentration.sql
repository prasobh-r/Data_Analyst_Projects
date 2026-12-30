/* =====================================================================
   06_sensitivity_and_concentration.sql
   Purpose : Test how robust the first retention results are.
             Run each query block separately (select it and press F5) and copy the result grid.
   Questions:
     Q1  Do a few very large trials drive the pooled retention?
     Q2  Does the pooled retention change when the largest trials are removed?
     Q3  Does it change when trials with a type 1 condition or non-participant units are removed?
     Q4  What is the retention of a typical TRIAL (each trial counts once) by segment?
     Q5  Does the duration pattern hold inside a phase (is it more than a phase effect)?
     Q6  Placebo vs active arm inside the SAME trial (removes differences between trials)
   ===================================================================== */
USE AACT_Funnel;
GO

/* ---------- Q1: the 15 largest trials ---------- */
SELECT TOP (15)
       nct_id, phase_label, sponsor_group, duration_band, group_count, started, completed, dropped,
       CAST(100.0 * retention AS DECIMAL(6,2))                        AS retention_pct,
       CAST(100.0 * started / SUM(started) OVER () AS DECIMAL(5,2))  AS pct_of_all_started
FROM dbo.vw_trial_funnel
ORDER BY started DESC;
GO

/* ---------- Q2: pooled retention after removing the N largest trials ---------- */
WITH ranked AS (
    SELECT nct_id, started, completed, ROW_NUMBER() OVER (ORDER BY started DESC) AS rk
    FROM dbo.vw_trial_funnel
)
SELECT v.n AS largest_trials_removed,
       COUNT(*)                AS trials_left,
       SUM(r.started)          AS started,
       SUM(r.completed)        AS completed,
       CAST(100.0 * SUM(r.completed) / SUM(r.started) AS DECIMAL(6,2)) AS pooled_retention_pct
FROM (VALUES (0), (5), (10), (20), (50)) AS v(n)
JOIN ranked r ON r.rk > v.n
GROUP BY v.n
ORDER BY v.n;
GO

/* ---------- Q3: scenarios ---------- */
SELECT scenario, trials, started, completed,
       CAST(100.0 * completed / started AS DECIMAL(6,2)) AS pooled_retention_pct
FROM (
    SELECT N'All analysis trials' AS scenario, COUNT(*) AS trials, SUM(started) AS started, SUM(completed) AS completed
    FROM dbo.vw_trial_funnel
    UNION ALL
    SELECT N'Without trials that also list a type 1 condition', COUNT(*), SUM(started), SUM(completed)
    FROM dbo.vw_trial_funnel WHERE has_type1_condition = 0
    UNION ALL
    SELECT N'Without trials counted in non-participant units', COUNT(*), SUM(started), SUM(completed)
    FROM dbo.vw_trial_funnel WHERE units_flag = 0
    UNION ALL
    SELECT N'Without both', COUNT(*), SUM(started), SUM(completed)
    FROM dbo.vw_trial_funnel WHERE has_type1_condition = 0 AND units_flag = 0
    UNION ALL
    SELECT N'Only trials that started after 2005', COUNT(*), SUM(started), SUM(completed)
    FROM dbo.vw_trial_funnel WHERE start_year > 2005
) s;
GO

/* ---------- Q4: each TRIAL counts once - median and quartiles of trial retention ---------- */
WITH seg AS (
    SELECT N'Trial duration' AS segment_type, duration_band AS segment_value, nct_id, started, completed, retention FROM dbo.vw_trial_funnel
    UNION ALL SELECT N'Phase',           phase_label,                          nct_id, started, completed, retention FROM dbo.vw_trial_funnel
    UNION ALL SELECT N'Enrollment size', COALESCE(enrollment_band, N'Unknown'), nct_id, started, completed, retention FROM dbo.vw_trial_funnel
    UNION ALL SELECT N'Sponsor group',   sponsor_group,                        nct_id, started, completed, retention FROM dbo.vw_trial_funnel
),
q AS (
    SELECT DISTINCT segment_type, segment_value,
           PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY retention) OVER (PARTITION BY segment_type, segment_value) AS p25,
           PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY retention) OVER (PARTITION BY segment_type, segment_value) AS p50,
           PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY retention) OVER (PARTITION BY segment_type, segment_value) AS p75
    FROM seg
),
a AS (
    SELECT segment_type, segment_value, COUNT(*) AS trials, SUM(started) AS started, SUM(completed) AS completed
    FROM seg GROUP BY segment_type, segment_value
)
SELECT a.segment_type, a.segment_value, a.trials,
       CAST(100.0 * q.p25 AS DECIMAL(6,2)) AS trial_retention_p25_pct,
       CAST(100.0 * q.p50 AS DECIMAL(6,2)) AS trial_retention_median_pct,
       CAST(100.0 * q.p75 AS DECIMAL(6,2)) AS trial_retention_p75_pct,
       CAST(100.0 * a.completed / a.started AS DECIMAL(6,2)) AS pooled_retention_pct,
       CASE WHEN a.trials < 30 THEN 1 ELSE 0 END AS small_segment
FROM a JOIN q ON q.segment_type = a.segment_type AND q.segment_value = a.segment_value
ORDER BY a.segment_type, a.segment_value;
GO

/* ---------- Q5: duration pattern inside each phase ---------- */
SELECT phase_label, duration_band,
       COUNT(DISTINCT nct_id)  AS trials,
       SUM(started)            AS started,
       SUM(completed)          AS completed,
       CAST(100.0 * SUM(completed) / SUM(started) AS DECIMAL(6,2)) AS pooled_retention_pct,
       CASE WHEN COUNT(DISTINCT nct_id) < 30 THEN 1 ELSE 0 END      AS small_segment
FROM dbo.vw_group_flow
WHERE phase_label IN (N'Phase 2', N'Phase 3', N'Phase 4', N'Not applicable')
GROUP BY phase_label, duration_band
ORDER BY phase_label, duration_band;
GO

/* ---------- Q6: placebo vs active arm inside the same trial (arm type is a title heuristic) ---------- */
WITH arm AS (
    SELECT nct_id,
           SUM(CASE WHEN arm_type_guess = 'placebo'         THEN started   ELSE 0 END) AS p_started,
           SUM(CASE WHEN arm_type_guess = 'placebo'         THEN completed ELSE 0 END) AS p_completed,
           SUM(CASE WHEN arm_type_guess = 'active_or_other' THEN started   ELSE 0 END) AS a_started,
           SUM(CASE WHEN arm_type_guess = 'active_or_other' THEN completed ELSE 0 END) AS a_completed
    FROM dbo.fact_group_flow
    GROUP BY nct_id
),
both_arms AS (
    SELECT *, CAST(p_completed AS FLOAT) / p_started AS p_ret, CAST(a_completed AS FLOAT) / a_started AS a_ret
    FROM arm
    WHERE p_started > 0 AND a_started > 0
)
SELECT COUNT(*)                                                   AS trials_with_both_arm_types,
       CAST(100.0 * SUM(p_completed) / SUM(p_started) AS DECIMAL(6,2)) AS placebo_pooled_pct,
       CAST(100.0 * SUM(a_completed) / SUM(a_started) AS DECIMAL(6,2)) AS active_pooled_pct,
       SUM(CASE WHEN p_ret > a_ret THEN 1 ELSE 0 END)             AS trials_placebo_higher,
       SUM(CASE WHEN p_ret < a_ret THEN 1 ELSE 0 END)             AS trials_active_higher,
       SUM(CASE WHEN p_ret = a_ret THEN 1 ELSE 0 END)             AS trials_equal,
       CAST(100.0 * AVG(p_ret - a_ret) AS DECIMAL(6,2))           AS mean_trial_difference_pp
FROM both_arms;
GO
