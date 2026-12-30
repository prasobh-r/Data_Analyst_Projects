/* =====================================================================
   04_data_quality_checks.sql
   Purpose : SQL version of the checks done in Python. Every line must show violations = 0 (or actual = expected).
   Expected totals come from the notebook 04 output (817,867 started / 701,280 completed / 116,587 dropped).
   ===================================================================== */
USE AACT_Funnel;
GO
WITH reasons AS (
    SELECT nct_id, group_id, SUM(participants) AS reason_participants
    FROM dbo.fact_dropout_reason GROUP BY nct_id, group_id
)
SELECT 'Groups where reasons <> dropped' AS check_name,
       COUNT(*) AS actual, 0 AS expected
FROM dbo.fact_group_flow g
LEFT JOIN reasons r ON r.nct_id = g.nct_id AND r.group_id = g.group_id
WHERE g.dropped <> COALESCE(r.reason_participants, 0)
UNION ALL
SELECT 'Groups where retention <> completed / started', COUNT(*), 0
FROM dbo.fact_group_flow
WHERE started > 0 AND ABS(retention - CAST(completed AS FLOAT) / started) > 0.000001
UNION ALL
SELECT 'Groups with started = 0', COUNT(*), 0 FROM dbo.fact_group_flow WHERE started = 0
UNION ALL
SELECT 'Trials without any group', COUNT(*), 0
FROM dbo.dim_trial t WHERE NOT EXISTS (SELECT 1 FROM dbo.fact_group_flow g WHERE g.nct_id = t.nct_id)
UNION ALL
SELECT 'Reported reason labels missing from the mapping', COUNT(*), 0
FROM dbo.fact_dropout_reason f
WHERE f.source = 'reported'
  AND NOT EXISTS (SELECT 1 FROM dbo.dim_reason_mapping m WHERE m.reason_clean = f.reason_clean)
UNION ALL
SELECT 'Reported reason rows whose category differs from the mapping', COUNT(*), 0
FROM dbo.fact_dropout_reason f
JOIN dbo.dim_reason_mapping m ON m.reason_clean = f.reason_clean
WHERE f.source = 'reported' AND m.reason_category <> f.reason_category
UNION ALL
SELECT 'Derived rows that are not "Reason not reported"', COUNT(*), 0
FROM dbo.fact_dropout_reason WHERE source = 'derived' AND reason_category <> N'Reason not reported'
UNION ALL
SELECT 'Total participants started (expected 817867)',   SUM(CONVERT(BIGINT, started)),   817867 FROM dbo.fact_group_flow
UNION ALL
SELECT 'Total participants completed (expected 701280)', SUM(CONVERT(BIGINT, completed)), 701280 FROM dbo.fact_group_flow
UNION ALL
SELECT 'Total participants dropped (expected 116587)',   SUM(CONVERT(BIGINT, dropped)),   116587 FROM dbo.fact_group_flow
UNION ALL
SELECT 'Trials in dim_trial (expected 1493)', COUNT(*), 1493 FROM dbo.dim_trial;
GO
