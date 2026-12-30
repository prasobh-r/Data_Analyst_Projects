/* =====================================================================
   13_flow_links.sql
   Purpose : Source / target / weight table (Dropped -> reason group -> reason category), kept at trial grain.
   Status  : OPTIONAL. Built for a Sankey visual that was replaced in the final dashboard by a dumbbell chart,
             so the final Power BI pages do not use it. Kept for completeness.
   ===================================================================== */
USE AACT_Funnel;
GO
CREATE OR ALTER VIEW dbo.vw_flow_links AS
SELECT r.nct_id, N'Dropped' AS source_node, r.reason_group AS target_node,
       SUM(CONVERT(BIGINT, r.participants)) AS participants
FROM dbo.vw_dropout_reason_primary r
GROUP BY r.nct_id, r.reason_group
UNION ALL
SELECT r.nct_id, r.reason_group, r.reason_category, SUM(CONVERT(BIGINT, r.participants))
FROM dbo.vw_dropout_reason_primary r
GROUP BY r.nct_id, r.reason_group, r.reason_category;
GO
/* Check: both levels must add up to 72,889 */
SELECT SUM(CASE WHEN source_node = N'Dropped' THEN participants END) AS level_1_total,
       SUM(CASE WHEN source_node <> N'Dropped' THEN participants END) AS level_2_total,
       COUNT(*) AS rows_in_view
FROM dbo.vw_flow_links;
GO
