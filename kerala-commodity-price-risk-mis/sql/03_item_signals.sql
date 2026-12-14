CREATE OR REPLACE TABLE kerala_prices.item_signals AS
SELECT item_id, month, state_avg,
       SAFE_DIVIDE(state_avg, LAG(state_avg) OVER w) - 1 AS mom,
       IF(COUNT(state_avg) OVER w12 >= 8,
          SAFE_DIVIDE(state_avg, AVG(state_avg) OVER w12) - 1, NULL) AS dev_vs_12m
FROM kerala_prices.monthly_item
WINDOW w   AS (PARTITION BY item_id ORDER BY month),
       w12 AS (PARTITION BY item_id ORDER BY month ROWS BETWEEN 12 PRECEDING AND 1 PRECEDING);