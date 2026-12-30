/* =====================================================================
   08_primary_population_and_adjusted_retention.sql
   Purpose : Define the primary analysis population and the primary retention metric, then repeat the key analyses.

   Findings from scripts 06 / 07 that lead to these rules
     1. Six trials count flow in units other than participants (units_flag = 1; 57,025 "started"). They are excluded.
     2. Some trials ended because the SPONSOR / STUDY stopped, so almost nobody "completed" (e.g. NCT03315143: 9,925 of
        10,584 participants stopped because the study / sites were terminated by the sponsor; retention 0%).
        This is not participant behaviour. A trial is called "administratively terminated" when >= 50% of its
        participants stopped for study / sponsor / administrative reasons. These trials are reported separately.
     3. In all other trials, participants who stopped for study / sponsor / administrative reasons are treated as censored:
            participant-attributable retention = completed / (started - administrative drop-outs)

   Run each block separately (select it, press F5) and copy the result grids.
   ===================================================================== */
USE AACT_Funnel;
GO

CREATE OR ALTER VIEW dbo.vw_trial_primary AS
WITH admin AS (
    SELECT nct_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id
)
SELECT tf.nct_id, tf.phase_label, tf.sponsor_group, tf.duration_band, tf.enrollment_band, tf.age_group,
       tf.start_year, tf.has_type1_condition, tf.units_flag,
       tf.group_count, tf.started, tf.completed, tf.dropped,
       COALESCE(a.admin_dropped, 0) AS admin_dropped,
       CAST(COALESCE(a.admin_dropped, 0) AS DECIMAL(18,6)) / NULLIF(tf.started, 0) AS admin_share_of_started,
       CASE WHEN COALESCE(a.admin_dropped, 0) >= 0.5 * tf.started THEN 1 ELSE 0 END AS administratively_terminated,
       CAST(tf.completed AS DECIMAL(18,6)) / NULLIF(tf.started - COALESCE(a.admin_dropped, 0), 0) AS retention_excl_admin
FROM dbo.vw_trial_funnel tf
LEFT JOIN admin a ON a.nct_id = tf.nct_id;
GO

/* ---------- A: population waterfall ---------- */
SELECT step, trials, started
FROM (
    SELECT 1 AS ord, N'All analysis trials' AS step, COUNT(*) AS trials, SUM(started) AS started FROM dbo.vw_trial_primary
    UNION ALL SELECT 2, N'Excluded: flow counted in non-participant units', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 1
    UNION ALL SELECT 3, N'Excluded: administratively terminated (>= 50% stopped by study / sponsor decision)', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 1
    UNION ALL SELECT 4, N'Primary population', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 0
) w
ORDER BY ord;
GO

/* ---------- B: the administratively terminated trials (largest first) ---------- */
SELECT TOP (40)
       nct_id, phase_label, duration_band, started, completed, dropped, admin_dropped,
       CAST(100.0 * admin_share_of_started AS DECIMAL(6,2)) AS admin_pct_of_started
FROM dbo.vw_trial_primary
WHERE units_flag = 0 AND administratively_terminated = 1
ORDER BY started DESC;
GO

/* ---------- C: primary population - crude and participant-attributable retention by segment ----------
   trial_* columns count each trial once (median and quartiles of participant-attributable retention per trial) */
WITH p AS (
    SELECT * FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 0
),
seg AS (
    SELECT N'All trials' AS segment_type, N'All' AS segment_value, nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Trial duration', duration_band, nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Phase',          phase_label,   nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Phase | duration', phase_label + N' | ' + duration_band, nct_id, started, completed, admin_dropped, retention_excl_admin
              FROM p WHERE phase_label IN (N'Phase 2', N'Phase 3', N'Phase 4', N'Not applicable')
),
q AS (
    SELECT DISTINCT segment_type, segment_value,
           PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY retention_excl_admin) OVER (PARTITION BY segment_type, segment_value) AS p25,
           PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY retention_excl_admin) OVER (PARTITION BY segment_type, segment_value) AS p50,
           PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY retention_excl_admin) OVER (PARTITION BY segment_type, segment_value) AS p75
    FROM seg
),
a AS (
    SELECT segment_type, segment_value, COUNT(*) AS trials, SUM(started) AS started,
           SUM(completed) AS completed, SUM(admin_dropped) AS admin_dropped
    FROM seg GROUP BY segment_type, segment_value
)
SELECT a.segment_type, a.segment_value, a.trials, a.started,
       CAST(100.0 * a.completed / a.started AS DECIMAL(6,2))                                     AS crude_pooled_pct,
       CAST(100.0 * a.completed / NULLIF(a.started - a.admin_dropped, 0) AS DECIMAL(6,2))       AS pooled_excl_admin_pct,
       CAST(100.0 * q.p25 AS DECIMAL(6,2)) AS trial_p25_pct,
       CAST(100.0 * q.p50 AS DECIMAL(6,2)) AS trial_median_pct,
       CAST(100.0 * q.p75 AS DECIMAL(6,2)) AS trial_p75_pct,
       CASE WHEN a.trials < 30 THEN 1 ELSE 0 END AS small_segment
FROM a
JOIN q ON q.segment_type = a.segment_type AND q.segment_value = a.segment_value
ORDER BY a.segment_type, a.segment_value;
GO

/* ---------- D: placebo vs active inside the same trial, primary population, stricter arm rule ----------
   A group title that contains "placebo" together with another component (and / + / plus / with / / / &)
   is NOT counted as a placebo arm (e.g. factorial designs such as "Vitamin D Placebo and Omega-3"). */
WITH admin AS (
    SELECT nct_id, group_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id, group_id
),
g AS (
    SELECT f.nct_id, f.group_id, f.started, f.completed, COALESCE(a.admin_dropped, 0) AS admin_dropped,
           CASE WHEN f.group_title LIKE N'%placebo%'
                 AND (f.group_title LIKE N'% and %' OR f.group_title LIKE N'%+%' OR f.group_title LIKE N'% plus %'
                      OR f.group_title LIKE N'% with %' OR f.group_title LIKE N'%/%' OR f.group_title LIKE N'%&%')
                THEN N'mixed_with_placebo' ELSE f.arm_type_guess END AS arm_strict
    FROM dbo.fact_group_flow f
    JOIN dbo.vw_trial_primary p ON p.nct_id = f.nct_id AND p.units_flag = 0 AND p.administratively_terminated = 0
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
both_arms AS (
    SELECT *, CAST(p_c AS FLOAT) / p_den AS p_ret, CAST(a_c AS FLOAT) / a_den AS a_ret
    FROM arm WHERE p_den > 0 AND a_den > 0
)
SELECT COUNT(*)                                                       AS trials_with_both_arm_types,
       CAST(100.0 * SUM(p_c) / SUM(p_den) AS DECIMAL(6,2))            AS placebo_pooled_pct,
       CAST(100.0 * SUM(a_c) / SUM(a_den) AS DECIMAL(6,2))            AS active_pooled_pct,
       SUM(CASE WHEN p_ret > a_ret THEN 1 ELSE 0 END)                 AS trials_placebo_higher,
       SUM(CASE WHEN p_ret < a_ret THEN 1 ELSE 0 END)                 AS trials_active_higher,
       SUM(CASE WHEN p_ret = a_ret THEN 1 ELSE 0 END)                 AS trials_equal,
       CAST(100.0 * AVG(p_ret - a_ret) AS DECIMAL(6,2))               AS mean_trial_difference_pp
FROM both_arms;
GO

/* ---------- E: how groups are classified (check of the arm rule) ---------- */
SELECT CASE WHEN f.group_title LIKE N'%placebo%'
             AND (f.group_title LIKE N'% and %' OR f.group_title LIKE N'%+%' OR f.group_title LIKE N'% plus %'
                  OR f.group_title LIKE N'% with %' OR f.group_title LIKE N'%/%' OR f.group_title LIKE N'%&%')
            THEN N'mixed_with_placebo' ELSE f.arm_type_guess END AS arm_strict,
       COUNT(*) AS groups, COUNT(DISTINCT f.nct_id) AS trials
FROM dbo.fact_group_flow f
GROUP BY CASE WHEN f.group_title LIKE N'%placebo%'
               AND (f.group_title LIKE N'% and %' OR f.group_title LIKE N'%+%' OR f.group_title LIKE N'% plus %'
                    OR f.group_title LIKE N'% with %' OR f.group_title LIKE N'%/%' OR f.group_title LIKE N'%&%')
              THEN N'mixed_with_placebo' ELSE f.arm_type_guess END
ORDER BY groups DESC;
GO
