/* =====================================================================
   09_low_retention_outliers.sql
   Purpose : In the primary population, "Not applicable" (non-drug) trials show pooled retention of 74.5% but a
             trial median of 90.8%, and the segment "Not applicable | 12-23 months" shows 47.7% pooled vs 90.8% median.
             A few large trials with many drop-outs must be responsible. Find them and see why participants stopped.
   Run each block separately (select it, press F5) and copy the result grids.
   ===================================================================== */
USE AACT_Funnel;
GO

/* ---------- A: primary-population trials with the most NON-administrative drop-outs ---------- */
SELECT TOP (15)
       nct_id, phase_label, duration_band, group_count, started, completed, dropped, admin_dropped,
       dropped - admin_dropped                                             AS non_admin_dropped,
       CAST(100.0 * retention_excl_admin AS DECIMAL(6,2))                  AS retention_excl_admin_pct
FROM dbo.vw_trial_primary
WHERE units_flag = 0 AND administratively_terminated = 0
ORDER BY dropped - admin_dropped DESC;
GO

/* ---------- B: why did participants stop in the five trials with the most non-administrative drop-outs? ---------- */
WITH top5 AS (
    SELECT TOP (5) nct_id
    FROM dbo.vw_trial_primary
    WHERE units_flag = 0 AND administratively_terminated = 0
    ORDER BY dropped - admin_dropped DESC
)
SELECT f.nct_id, f.reason_category, f.reason_clean, SUM(f.participants) AS participants
FROM dbo.fact_dropout_reason f
JOIN top5 t ON t.nct_id = f.nct_id
GROUP BY f.nct_id, f.reason_category, f.reason_clean
ORDER BY f.nct_id, participants DESC;
GO

/* ---------- C: the largest "Not applicable" trials of 12-23 months ---------- */
SELECT TOP (10)
       nct_id, started, completed, dropped, admin_dropped,
       CAST(100.0 * retention_excl_admin AS DECIMAL(6,2)) AS retention_excl_admin_pct
FROM dbo.vw_trial_primary
WHERE units_flag = 0 AND administratively_terminated = 0
  AND phase_label = N'Not applicable' AND duration_band = N'12-23 months'
ORDER BY started DESC;
GO

/* ---------- D: titles and flow of the groups in the trial with the most non-administrative drop-outs ---------- */
SELECT g.nct_id, g.group_id, g.group_title, g.started, g.completed, g.dropped, g.reason_status
FROM dbo.fact_group_flow g
WHERE g.nct_id = (SELECT TOP (1) nct_id
                  FROM dbo.vw_trial_primary
                  WHERE units_flag = 0 AND administratively_terminated = 0
                  ORDER BY dropped - admin_dropped DESC)
ORDER BY g.group_id;
GO
