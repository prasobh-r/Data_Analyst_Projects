SELECT d.year, COUNT(*) AS row_count
FROM kerala_prices.fact_daily_prices_clean f
JOIN kerala_prices.dim_date d USING (date_id)
GROUP BY d.year ORDER BY d.year;

SELECT
  COUNTIF(price IS NULL) AS missing_price,
  COUNTIF(price <= 0)    AS non_positive_price,
  COUNT(*) - COUNT(DISTINCT CONCAT(date_id,'-',district_id,'-',item_id)) AS duplicate_keys
FROM kerala_prices.fact_daily_prices_clean;