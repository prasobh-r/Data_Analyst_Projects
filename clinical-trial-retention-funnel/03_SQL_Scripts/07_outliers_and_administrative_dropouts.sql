/* =====================================================================
   07_outliers_and_administrative_dropouts.sql
   Purpose : Explain the unusual large trials found in Q1 and measure how much of the "drop-out" is
             administrative (study / sponsor decisions) rather than a participant leaving.
   Run each block separately (select it, press F5) and copy the result grids.
   ===================================================================== */
USE AACT_Funnel;
GO

/* ---------- A: the 15 largest trials with data-quality flags ---------- */
SELECT TOP (15)
       nct_id, phase_label, sponsor_group, started, completed, dropped,
       CAST(100.0 * retention AS DECIMAL(6,2)) AS retention_pct,
       units_flag, has_type1_condition
FROM dbo.vw_trial_funnel
ORDER BY started DESC;
GO

/* ---------- B: groups and drop-out reasons of the trials that stand out ---------- */
SELECT nct_id, group_id, group_title, arm_type_guess, started, completed, dropped, reason_status
FROM dbo.fact_group_flow
WHERE nct_id IN ('NCT03315143', 'NCT02587936', 'NCT04289753', 'NCT01633177')
ORDER BY nct_id, group_id;

SELECT nct_id, group_id, reason_clean, reason_category, participants, source
FROM dbo.fact_dropout_reason
WHERE nct_id IN ('NCT03315143', 'NCT02587936', 'NCT04289753', 'NCT01633177')
ORDER BY nct_id, participants DESC;
GO

/* ---------- C: trials with the most administrative drop-outs ---------- */
WITH admin AS (
    SELECT nct_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id
)
SELECT TOP (15)
       tf.nct_id, tf.phase_label, tf.started, tf.dropped, a.admin_dropped,
       CAST(100.0 * a.admin_dropped / NULLIF(tf.dropped, 0) AS DECIMAL(6,2)) AS admin_pct_of_trial_dropouts,
       CAST(100.0 * tf.retention AS DECIMAL(6,2))                            AS retention_pct
FROM dbo.vw_trial_funnel tf
JOIN admin a ON a.nct_id = tf.nct_id
ORDER BY a.admin_dropped DESC;
GO

/* ---------- D: retention with and without administrative drop-outs (overall, by duration, by phase) ----------
   retention_excl_admin_pct = completed / (started - administrative drop-outs):
   participants who stopped because the STUDY ended or was changed are not counted as participant drop-outs. */
WITH admin AS (
    SELECT nct_id, group_id, SUM(participants) AS admin_dropped
    FROM dbo.fact_dropout_reason
    WHERE reason_category = N'Study / sponsor / administrative'
    GROUP BY nct_id, group_id
),
base AS (
    SELECT v.nct_id, v.group_id, v.started, v.completed, v.duration_band, v.phase_label,
           COALESCE(a.admin_dropped, 0) AS admin_dropped
    FROM dbo.vw_group_flow v
    LEFT JOIN admin a ON a.nct_id = v.nct_id AND a.group_id = v.group_id
),
seg AS (
    SELECT N'All trials' AS segment_type, N'All' AS segment_value, nct_id, started, completed, admin_dropped FROM base
    UNION ALL SELECT N'Trial duration', duration_band, nct_id, started, completed, admin_dropped FROM base
    UNION ALL SELECT N'Phase',          phase_label,   nct_id, started, completed, admin_dropped FROM base
)
SELECT segment_type, segment_value,
       COUNT(DISTINCT nct_id) AS trials,
       SUM(started)           AS started,
       SUM(completed)         AS completed,
       SUM(admin_dropped)     AS admin_dropped,
       CAST(100.0 * SUM(completed) / SUM(started) AS DECIMAL(6,2)) AS retention_pct,
       CAST(100.0 * SUM(completed) / NULLIF(SUM(started) - SUM(admin_dropped), 0) AS DECIMAL(6,2)) AS retention_excl_admin_pct,
       CASE WHEN COUNT(DISTINCT nct_id) < 30 THEN 1 ELSE 0 END AS small_segment
FROM seg
GROUP BY segment_type, segment_value
ORDER BY segment_type, segment_value;
GO
