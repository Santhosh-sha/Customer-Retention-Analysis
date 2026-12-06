-- =============================================================
-- 01_create_and_load.sql
-- Creates the database and loads the cleaned CSV produced by
-- notebooks/01_data_cleaning.ipynb.  Tested on MySQL 8.0.
--
-- Before running:
--   1. Enable local file loading (once):  SET GLOBAL local_infile = 1;
--   2. In MySQL Workbench: Edit connection > Advanced > Others:  OPT_LOCAL_INFILE=1
--   3. Change the file path below to where sales_clean.csv is on your laptop
--      (use forward slashes, e.g. C:/Projects/customer-retention-analysis/data/clean/sales_clean.csv)
-- =============================================================

CREATE DATABASE IF NOT EXISTS retail_analysis;
USE retail_analysis;

DROP TABLE IF EXISTS sales;
CREATE TABLE sales (
    invoice        VARCHAR(10)    NOT NULL,
    stock_code     VARCHAR(20)    NOT NULL,
    description    VARCHAR(255),
    quantity       INT            NOT NULL,
    invoice_date   DATETIME       NOT NULL,
    price          DECIMAL(10,2)  NOT NULL,
    revenue        DECIMAL(12,2)  NOT NULL,
    customer_id    INT            NULL,       -- NULL = guest checkout
    country        VARCHAR(50),
    order_month    CHAR(7),
    weekday        VARCHAR(10),
    order_hour     TINYINT,
    is_registered  TINYINT(1)
);

LOAD DATA LOCAL INFILE 'C:/Projects/customer-retention-analysis/data/clean/sales_clean.csv'
INTO TABLE sales
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(invoice, stock_code, description, quantity, invoice_date, price, revenue,
 @customer_id, country, order_month, weekday, order_hour, @is_registered)
SET customer_id   = NULLIF(@customer_id, ''),
    is_registered = (TRIM(@is_registered) = 'True');

-- Indexes make the customer and date queries much faster on ~1M rows
CREATE INDEX idx_sales_customer ON sales (customer_id);
CREATE INDEX idx_sales_date     ON sales (invoice_date);
CREATE INDEX idx_sales_invoice  ON sales (invoice);

-- Sanity check: should return 1,003,335 rows and about 19,359,224 revenue
SELECT COUNT(*) AS row_count, ROUND(SUM(revenue), 2) AS total_revenue FROM sales;
