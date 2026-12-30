/* =====================================================================
   10_final_primary_population_and_views.sql
   Purpose : Finalise the primary analysis population and create the views that Power BI will read.

   Primary population = trials that
     - count flow in participants (units_flag = 0)
     - were not administratively terminated (< 50% of participants stopped by study / sponsor / administrative decision)
     - are not on the manual exclusion list (dbo.trial_manual_exclusion)

   Manual exclusion (documented, auditable):
     NCT05315908 - outreach messaging trial ("Automated Call" vs "Text Messaging"). 9,120 started, 37 completed;
     all 9,083 drop-outs are labelled "lost to follow-up". "Completed" here does not measure retention of enrolled
     participants. This one trial holds 44% of the participants in the segment "Not applicable | 12-23 months".

   Run each block separately (select it, press F5).
   ===================================================================== */
USE AACT_Funnel;
GO

/* ---------- 1: manual exclusion list (no foreign key, so that script 03 can reload dim_trial) ---------- */
DROP TABLE IF EXISTS dbo.trial_manual_exclusion;
CREATE TABLE dbo.trial_manual_exclusion (
    nct_id VARCHAR(11)   NOT NULL CONSTRAINT PK_trial_manual_exclusion PRIMARY KEY,
    reason NVARCHAR(400) NOT NULL
);
INSERT dbo.trial_manual_exclusion (nct_id, reason)
VALUES (N'NCT05315908',
        N'Outreach messaging trial: 99.6% of participants recorded as lost to follow-up; "completed" does not measure retention of enrolled participants.');
GO

/* ---------- 2: views ---------- */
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
       CASE WHEN m.nct_id IS NOT NULL THEN 1 ELSE 0 END                            AS manually_excluded,
       CASE WHEN tf.units_flag = 0
             AND COALESCE(a.admin_dropped, 0) < 0.5 * tf.started
             AND m.nct_id IS NULL THEN 1 ELSE 0 END                                AS in_primary_population,
       CAST(tf.completed AS DECIMAL(18,6)) / NULLIF(tf.started - COALESCE(a.admin_dropped, 0), 0) AS retention_excl_admin
FROM dbo.vw_trial_funnel tf
LEFT JOIN admin a ON a.nct_id = tf.nct_id
LEFT JOIN dbo.trial_manual_exclusion m ON m.nct_id = tf.nct_id;
GO

CREATE OR ALTER VIEW dbo.vw_trial_primary_population AS
SELECT * FROM dbo.vw_trial_primary WHERE in_primary_population = 1;
GO

CREATE OR ALTER VIEW dbo.vw_retention_primary_by_segment AS
WITH p AS (SELECT * FROM dbo.vw_trial_primary_population),
seg AS (
    SELECT N'All trials' AS segment_type, N'All' AS segment_value, nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Trial duration',  duration_band,                          nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Phase',           phase_label,                            nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Enrollment size', COALESCE(enrollment_band, N'Unknown'),  nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Sponsor group',   sponsor_group,                          nct_id, started, completed, admin_dropped, retention_excl_admin FROM p
    UNION ALL SELECT N'Phase | duration', phase_label + N' | ' + duration_band,  nct_id, started, completed, admin_dropped, retention_excl_admin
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
       CAST(100.0 * a.completed / a.started AS DECIMAL(6,2))                               AS crude_pooled_pct,
       CAST(100.0 * a.completed / NULLIF(a.started - a.admin_dropped, 0) AS DECIMAL(6,2)) AS pooled_excl_admin_pct,
       CAST(100.0 * q.p25 AS DECIMAL(6,2)) AS trial_p25_pct,
       CAST(100.0 * q.p50 AS DECIMAL(6,2)) AS trial_median_pct,
       CAST(100.0 * q.p75 AS DECIMAL(6,2)) AS trial_p75_pct,
       CASE WHEN a.trials < 30 THEN 1 ELSE 0 END AS small_segment
FROM a
JOIN q ON q.segment_type = a.segment_type AND q.segment_value = a.segment_value;
GO

CREATE OR ALTER VIEW dbo.vw_reason_summary_primary AS
WITH p AS (SELECT nct_id FROM dbo.vw_trial_primary_population),
f AS (SELECT r.nct_id, r.group_id, r.reason_category, r.participants
      FROM dbo.fact_dropout_reason r JOIN p ON p.nct_id = r.nct_id),
tot AS (SELECT COUNT(*) AS trials_total FROM p),
dropped_all AS (SELECT SUM(CONVERT(BIGINT, participants)) AS pp FROM f),
dropped_rep AS (SELECT SUM(CONVERT(BIGINT, participants)) AS pp FROM f WHERE reason_category <> N'Reason not reported')
SELECT c.sort_order, c.reason_group, c.reason_category,
       COUNT(DISTINCT CASE WHEN f.nct_id IS NOT NULL THEN CONCAT(f.nct_id, N'|', f.group_id) END) AS groups_with_reason,
       COUNT(DISTINCT f.nct_id)                          AS trials_with_reason,
       COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0) AS participants,
       CAST(100.0 * COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0) / a.pp AS DECIMAL(6,2)) AS pct_of_all_dropped_participants,
       CASE WHEN c.reason_category <> N'Reason not reported'
            THEN CAST(100.0 * COALESCE(SUM(CONVERT(BIGINT, f.participants)), 0) / r.pp AS DECIMAL(6,2)) END AS pct_of_participants_with_reason,
       CAST(100.0 * COUNT(DISTINCT f.nct_id) / t.trials_total AS DECIMAL(6,2))                 AS pct_of_trials
FROM dbo.dim_reason_category c
LEFT JOIN f ON f.reason_category = c.reason_category
CROSS JOIN tot t
CROSS JOIN dropped_all a
CROSS JOIN dropped_rep r
GROUP BY c.sort_order, c.reason_group, c.reason_category, a.pp, r.pp, t.trials_total;
GO

/* ---------- 3: waterfall (expected: 1493 / 6 / 32 / 1 / 1454, started 724,273 in the primary population) ---------- */
SELECT step, trials, started
FROM (
    SELECT 1 AS ord, N'All analysis trials' AS step, COUNT(*) AS trials, SUM(started) AS started FROM dbo.vw_trial_primary
    UNION ALL SELECT 2, N'Excluded: flow counted in non-participant units', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 1
    UNION ALL SELECT 3, N'Excluded: administratively terminated', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 1
    UNION ALL SELECT 4, N'Excluded: manual (outreach messaging trial)', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary WHERE units_flag = 0 AND administratively_terminated = 0 AND manually_excluded = 1
    UNION ALL SELECT 5, N'Primary population', COUNT(*), SUM(started)
              FROM dbo.vw_trial_primary_population
) w
ORDER BY ord;
GO

/* ---------- 4: other extreme cases still in the primary population (retention < 20%, at least 50 participants) ---------- */
SELECT nct_id, phase_label, duration_band, started, completed, dropped,
       CAST(100.0 * retention_excl_admin AS DECIMAL(6,2)) AS retention_excl_admin_pct
FROM dbo.vw_trial_primary_population
WHERE retention_excl_admin < 0.20 AND started >= 50
ORDER BY started DESC;
GO

/* ---------- 5: final segment results ---------- */
SELECT * FROM dbo.vw_retention_primary_by_segment ORDER BY segment_type, segment_value;
GO

/* ---------- 6: final reason summary ---------- */
SELECT * FROM dbo.vw_reason_summary_primary ORDER BY sort_order;
GO

/* ---------- 7: placebo vs active inside the same trial (primary population, stricter arm rule) ---------- */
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
both_arms AS (
    SELECT *, CAST(p_c AS FLOAT) / p_den AS p_ret, CAST(a_c AS FLOAT) / a_den AS a_ret
    FROM arm WHERE p_den > 0 AND a_den > 0
)
SELECT COUNT(*)                                            AS trials_with_both_arm_types,
       CAST(100.0 * SUM(p_c) / SUM(p_den) AS DECIMAL(6,2)) AS placebo_pooled_pct,
       CAST(100.0 * SUM(a_c) / SUM(a_den) AS DECIMAL(6,2)) AS active_pooled_pct,
       SUM(CASE WHEN p_ret > a_ret THEN 1 ELSE 0 END)      AS trials_placebo_higher,
       SUM(CASE WHEN p_ret < a_ret THEN 1 ELSE 0 END)      AS trials_active_higher,
       SUM(CASE WHEN p_ret = a_ret THEN 1 ELSE 0 END)      AS trials_equal,
       CAST(100.0 * AVG(p_ret - a_ret) AS DECIMAL(6,2))    AS mean_trial_difference_pp
FROM both_arms;
GO
