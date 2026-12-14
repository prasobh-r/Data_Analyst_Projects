SELECT COUNT(*) AS rows_total,
       COUNTIF(dev_vs_12m IS NULL) AS dev_null
FROM kerala_prices.item_signals;

SELECT m.month, m.state_avg
FROM kerala_prices.monthly_item m
JOIN kerala_prices.dim_item i USING (item_id)
WHERE i.item_name_clean = 'Tomato'
ORDER BY m.month DESC LIMIT 3;