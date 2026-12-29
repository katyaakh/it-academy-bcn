-- Sprint 4 (S4.01) - BigQuery Avançat & Analytics Engineering
 
-- NIVELL 1
  
-- Exercici 1: transactions of German companies on 12 March 2022
SELECT t.*, c.company_name, c.country
FROM `sprint3-analytics-ekaterina-a.sprint3_silver.transactions_clean` AS t
JOIN `sprint3-analytics-ekaterina-a.sprint3_bronze.companies_raw` AS c
  ON t.business_id = c.company_id
WHERE DATE(t.timestamp) = '2022-03-12'
  AND c.country = 'Germany'
ORDER BY t.timestamp;

-- Exercici 2, Pas 1: same data with random dates in the last 50 days

CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_silver.transactions_recent` AS
SELECT
  * EXCEPT (timestamp),
  TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL CAST(RAND() * 50 AS INT64) DAY) AS timestamp
FROM `sprint3-analytics-ekaterina-a.sprint3_silver.transactions_clean`;


-- Exercici 2, Pas 2: partitioned and clustered fact table
CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized`
PARTITION BY DATE(timestamp)
CLUSTER BY business_id
AS
SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_silver.transactions_recent`;


-- Exercici 3: benchmark. Do NOT run these, only read the validator.
-- Pas 1: 
SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_silver.transactions_recent`
WHERE DATE(timestamp) >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY);

-- Pas 2: optimised table (only the FROM changes)
SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized`
WHERE DATE(timestamp) >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY);


-- Exercici 4: materialised view with total sales per day
CREATE OR REPLACE MATERIALIZED VIEW `sprint3-analytics-ekaterina-a.sprint3_gold.mv_daily_sales` AS
SELECT
  DATE(timestamp) AS data,
  SUM(amount) AS vendes_totals,
  COUNT(*) AS num_transaccions
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized`
WHERE declined = 0
GROUP BY data;

SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.mv_daily_sales`
ORDER BY data DESC;

-- NIVELL 2
-- Preparation: users_combined (American + European users)
CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_silver.users_combined` AS
SELECT
  id AS user_id,
  * EXCEPT (id, birth_date),
  SAFE.PARSE_DATE('%b %e, %Y', birth_date) AS birth_date,
  'American' AS origin
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.american_users_raw`
UNION ALL
SELECT
  id AS user_id,
  * EXCEPT (id, birth_date),
  SAFE.PARSE_DATE('%b %e, %Y', birth_date) AS birth_date,
  'European' AS origin
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.european_users_raw`;


-- Exercici 1: VIP customers (more than 500 EUR in total)
WITH VIP_Stats AS (
  SELECT
    user_id,
    COUNT(*) AS num_compres,
    ROUND(AVG(amount), 2) AS tiquet_mig,
    MAX(amount) AS max_compra,
    ROUND(SUM(amount), 2) AS total_gastat
  FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized`
  WHERE declined = 0
  GROUP BY user_id
  HAVING SUM(amount) > 500
)
SELECT
  v.user_id,
  CONCAT(u.name, ' ', u.surname) AS nom_complet,
  u.email,
  v.num_compres,
  v.tiquet_mig,
  v.max_compra,
  v.total_gastat
FROM VIP_Stats AS v
JOIN `sprint3-analytics-ekaterina-a.sprint3_silver.users_combined` AS u
  ON u.user_id = v.user_id
ORDER BY v.total_gastat DESC;

-- Exercici 2: day-over-day growth
WITH vendes AS (
  SELECT
    data,
    vendes_totals,
    LAG(vendes_totals) OVER (ORDER BY data) AS vendes_dia_anterior
  FROM `sprint3-analytics-ekaterina-a.sprint3_gold.mv_daily_sales`
)
SELECT
  data AS Data,
  ROUND(vendes_totals, 2) AS Vendes_Avui,
  ROUND(vendes_dia_anterior, 2) AS Vendes_Ahir,
  ROUND(SAFE_DIVIDE(vendes_totals - vendes_dia_anterior, vendes_dia_anterior) * 100, 2) AS Diff_Percentual
FROM vendes
ORDER BY Data;

-- Exercici 3: running total, restarting every 1 January
SELECT
  data AS Data,
  ROUND(vendes_totals, 2) AS Vendes_Dia,
  ROUND(SUM(vendes_totals) OVER (
    PARTITION BY EXTRACT(YEAR FROM data)
    ORDER BY data
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ), 2) AS Vendes_Acumulades_YTD
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.mv_daily_sales`
ORDER BY Data;

-- Exercici 4: 3d purchase and average of the first 3
WITH primeres_tres AS (
  SELECT
    user_id,
    timestamp,
    amount,
    ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY timestamp, transaction_id) AS num_compra
  FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized`
  WHERE declined = 0
  QUALIFY num_compra <= 3
),
resum AS (
  SELECT
    user_id,
    MAX(IF(num_compra = 3, timestamp, NULL)) AS data_3a_compra,
    MAX(IF(num_compra = 3, amount, NULL)) AS import_3a_compra,
    ROUND(AVG(amount), 2) AS mitjana_3_primeres
  FROM primeres_tres
  GROUP BY user_id
  HAVING COUNT(*) = 3
)
SELECT
  r.user_id,
  CONCAT(u.name, ' ', u.surname) AS nom_complet,
  u.email,
  r.data_3a_compra,
  r.import_3a_compra,
  r.mitjana_3_primeres
FROM resum AS r
JOIN `sprint3-analytics-ekaterina-a.sprint3_silver.users_combined` AS u
  ON u.user_id = r.user_id
ORDER BY r.user_id;


-- NIVELL 3

-- Exercici 1: flat table, one row per product sold
CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_gold.dim_transactions_flat` AS
SELECT
  t.transaction_id,
  t.timestamp,
  t.amount AS total_ticket,
  p.product_id AS product_sku,
  p.name AS product_name,
  p.price AS product_price
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized` AS t
CROSS JOIN UNNEST(t.product_ids) AS sold_product_id
JOIN `sprint3-analytics-ekaterina-a.sprint3_silver.products_clean` AS p
  ON p.product_id = sold_product_id
WHERE t.declined = 0;



-- Exercici 2: top 5 products by name 
SELECT product_name, COUNT(*) AS unitats_venudes
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.dim_transactions_flat`
GROUP BY product_name
ORDER BY unitats_venudes DESC
LIMIT 5;

--   top 5 by product code
SELECT product_sku, product_name, COUNT(*) AS unitats_venudes
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.dim_transactions_flat`
GROUP BY product_sku, product_name
ORDER BY unitats_venudes DESC
LIMIT 5;

-- Exercici 3, Pas 1: tax function
CREATE OR REPLACE FUNCTION `sprint3-analytics-ekaterina-a.sprint3_gold.calculate_tax`(amount FLOAT64)
RETURNS FLOAT64
AS (ROUND(amount * 1.21, 2));

-- Exercici 3, Pas 2: updated table 
CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_gold.dim_transactions_flat` AS
SELECT
  t.transaction_id,
  t.timestamp,
  t.amount AS total_ticket,
  p.product_id AS product_sku,
  p.name AS product_name,
  p.price AS product_price,
  `sprint3-analytics-ekaterina-a.sprint3_gold.calculate_tax`(p.price) AS product_price_tax_inc
FROM `sprint3-analytics-ekaterina-a.sprint3_gold.fact_transactions_optimized` AS t
CROSS JOIN UNNEST(t.product_ids) AS sold_product_id
JOIN `sprint3-analytics-ekaterina-a.sprint3_silver.products_clean` AS p
  ON p.product_id = sold_product_id
WHERE t.declined = 0;