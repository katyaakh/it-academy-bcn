-- Nivel 1


-- ex 1

CREATE SCHEMA `sprint3-analytics-ekaterina-a.sprint3_silver`
OPTIONS(
 location = 'EU',
 description = 'Silver '
);

-- ex 2

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw`
OPTIONS (
format = 'CSV',
uris = ['gs://bootcamp-data-analytics-public/ERP/transactions.csv'],
field_delimiter = ';'
);

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.companies_raw`
OPTIONS (
format = 'CSV',
uris = ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
field_delimiter = ';'
);

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.american_users_raw`
OPTIONS (
format = 'CSV',
uris = ['gs://bootcamp-data-analytics-public/CRM/american_users.csv'],
field_delimiter = ';'
);

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.european_users_raw`
OPTIONS (
format = 'CSV',
uris = ['gs://bootcamp-data-analytics-public/CRM/european_users.csv'],
field_delimiter = ';'
);

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.credit_cards_raw`
OPTIONS (
format = 'CSV',
uris = ['gs://bootcamp-data-analytics-public/CRM/credit_cards.csv'],
field_delimiter = ';'
);

-- ex 3

SELECT table_name
from sprint3-analytics-ekaterina-a.sprint3_bronze.INFORMATION_SCHEMA.TABLES;

SELECT 
  table_name, 
  table_type,
  CASE 
    WHEN table_type = 'EXTERNAL' THEN 'Externa'
    WHEN table_type = 'BASE TABLE' THEN 'Nativa'
    ELSE table_type 
  END AS explicacion
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.INFORMATION_SCHEMA.TABLES`
ORDER BY table_type DESC;

CREATE OR REPLACE EXTERNAL TABLE
`sprint3-analytics-ekaterina-a.sprint3_bronze.companies_raw`
(
    company_id STRING,
    company_name STRING,
    phone STRING,
    email STRING,
    country STRING,
    website STRING
)
OPTIONS (
    format = 'CSV',
    uris = ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
    skip_leading_rows = 1
);

-- ex 4

CREATE OR REPLACE TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native`
AS
SELECT * FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw`;


SELECT * FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native`;

SELECT * FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native` LIMIT 10;

SELECT id FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native`;

-- ex 5
SELECT 
    DATE(timestamp) AS fecha, 
    ROUND(SUM(amount), 2) AS ingresos_totales
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native`
WHERE EXTRACT(YEAR FROM timestamp) = 2021 AND declined = 0
GROUP BY fecha
ORDER BY ingresos_totales DESC
LIMIT 5;

-- ex6

CREATE OR REPLACE EXTERNAL TABLE `sprint3-analytics-ekaterina-a.sprint3_bronze.companies_raw`
(
  company_id STRING,
  company_name STRING,
  phone STRING,
  email STRING,
  country STRING,
  website STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['gs://bootcamp-data-analytics-public/ERP/companies.csv'],
  skip_leading_rows = 1
);

SELECT c.company_name, c.country, DATE(t.timestamp) AS transaction_date
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw_native` AS t
INNER JOIN `sprint3-analytics-ekaterina-a.sprint3_bronze.companies_raw` AS c
  ON t.business_id = c.company_id
WHERE
  t.amount BETWEEN 100 AND 200
  AND DATE(t.timestamp) IN ('2015-04-29', '2018-07-20', '2024-03-13')
  AND t.declined = 0
ORDER BY transaction_date DESC;


-- Nivel 2
-- ex 1

SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.products_raw`
LIMIT 10;

CREATE OR REPLACE TABLE
`sprint3-analytics-ekaterina-a.sprint3_silver.products_clean` AS

SELECT
    id AS product_id,
    product_name AS name,
    SAFE_CAST(REPLACE(warehouse_id, 'WH-', '') AS INT64)
        AS warehouse_id,
    SAFE_CAST(
        REGEXP_REPLACE(CAST(price AS STRING), r'[$€£]', '')
        AS FLOAT64
    ) AS price,
    weight
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.products_raw`;


SELECT *
FROM `sprint3-analytics-ekaterina-a.sprint3_silver.products_clean`
LIMIT 10;


SELECT
    column_name,
    data_type
FROM
    `sprint3-analytics-ekaterina-a.sprint3_silver.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'products_clean'
ORDER BY ordinal_position;

-- ex 2


CREATE OR REPLACE TABLE
`sprint3-analytics-ekaterina-a.sprint3_silver.transactions_clean` AS
SELECT
    id AS transaction_id,
    * EXCEPT(id) REPLACE (
        IFNULL(SAFE_CAST(amount AS FLOAT64), 0)
            AS amount,
        SAFE_CAST(timestamp AS TIMESTAMP)
            AS timestamp,
        SAFE_CAST(lat AS FLOAT64)
            AS lat,
        SAFE_CAST(longitude AS FLOAT64)
            AS longitude,
        CASE
            WHEN SAFE_CAST(declined AS INT64) IN (0, 1)
            THEN SAFE_CAST(declined AS INT64)
            ELSE NULL
        END AS declined,
        ARRAY(
            SELECT SAFE_CAST(TRIM(product) AS INT64)
            FROM UNNEST(SPLIT(product_ids, ',')) AS product
            WHERE SAFE_CAST(TRIM(product) AS INT64) IS NOT NULL
        ) AS product_ids
    )
FROM `sprint3-analytics-ekaterina-a.sprint3_bronze.transactions_raw`;