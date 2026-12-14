CREATE OR REPLACE TABLE kerala_prices.district_month AS
SELECT f.item_id, f.district_id,
       DATE_TRUNC(d.full_date, MONTH) AS month,
       AVG(f.price) AS d_avg,
       COUNT(*)     AS n_obs
FROM kerala_prices.fact_daily_prices_clean f
JOIN kerala_prices.dim_date d USING (date_id)
GROUP BY f.item_id, f.district_id, month
HAVING COUNT(*) >= 5;

CREATE OR REPLACE TABLE kerala_prices.monthly_item AS
SELECT item_id, month,
       AVG(d_avg) AS state_avg,
       COUNT(*)   AS n_districts,
       IF(COUNT(*) >= 3, SAFE_DIVIDE(STDDEV(d_avg), AVG(d_avg)), NULL) AS disp_cv
FROM kerala_prices.district_month
GROUP BY item_id, month;