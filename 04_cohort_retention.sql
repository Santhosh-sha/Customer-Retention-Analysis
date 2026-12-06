-- =============================================================
-- 04_cohort_retention.sql : monthly cohort retention
-- A cohort = all customers whose FIRST purchase was in the same month.
-- month_index = months since that first purchase (0 = first month).
-- Database: retail_analysis (MySQL 8.0)
-- Note: the 2009-12 cohort includes customers who were already buying before
--       the data starts, so it is excluded from the new-customer averages (Q3).
-- =============================================================
USE retail_analysis;

-- Q1. Retention table in long format (one row per cohort and month)
WITH customer_months AS (
    SELECT DISTINCT customer_id,
           YEAR(invoice_date) * 12 + MONTH(invoice_date) AS month_num
    FROM sales
    WHERE customer_id IS NOT NULL
),
first_month AS (
    SELECT customer_id, MIN(month_num) AS cohort_num
    FROM customer_months
    GROUP BY customer_id
),
activity AS (
    SELECT f.cohort_num,
           c.month_num - f.cohort_num AS month_index,
           COUNT(DISTINCT c.customer_id) AS active_customers
    FROM customer_months c
    JOIN first_month f ON f.customer_id = c.customer_id
    GROUP BY f.cohort_num, c.month_num - f.cohort_num
)
SELECT CONCAT(FLOOR((cohort_num - 1) / 12), '-', LPAD(MOD(cohort_num - 1, 12) + 1, 2, '0')) AS cohort_month,
       month_index,
       active_customers,
       FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_num ORDER BY month_index) AS cohort_size,
       ROUND(100.0 * active_customers
             / FIRST_VALUE(active_customers) OVER (PARTITION BY cohort_num ORDER BY month_index), 1) AS retention_pct
FROM activity
ORDER BY cohort_num, month_index;


-- Q2. Retention matrix for the first 12 cohorts, months 0-6 (pivot with CASE)
WITH customer_months AS (
    SELECT DISTINCT customer_id, YEAR(invoice_date) * 12 + MONTH(invoice_date) AS month_num
    FROM sales WHERE customer_id IS NOT NULL
),
first_month AS (
    SELECT customer_id, MIN(month_num) AS cohort_num FROM customer_months GROUP BY customer_id
),
activity AS (
    SELECT f.cohort_num, c.month_num - f.cohort_num AS m, COUNT(DISTINCT c.customer_id) AS n
    FROM customer_months c JOIN first_month f ON f.customer_id = c.customer_id
    GROUP BY f.cohort_num, c.month_num - f.cohort_num
)
SELECT CONCAT(FLOOR((cohort_num - 1) / 12), '-', LPAD(MOD(cohort_num - 1, 12) + 1, 2, '0')) AS cohort_month,
       MAX(CASE WHEN m = 0 THEN n END)                                        AS cohort_size,
       ROUND(100.0 * MAX(CASE WHEN m = 1 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m1_pct,
       ROUND(100.0 * MAX(CASE WHEN m = 2 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m2_pct,
       ROUND(100.0 * MAX(CASE WHEN m = 3 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m3_pct,
       ROUND(100.0 * MAX(CASE WHEN m = 4 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m4_pct,
       ROUND(100.0 * MAX(CASE WHEN m = 5 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m5_pct,
       ROUND(100.0 * MAX(CASE WHEN m = 6 THEN n END) / MAX(CASE WHEN m = 0 THEN n END), 1) AS m6_pct
FROM activity
GROUP BY cohort_num
ORDER BY cohort_num
LIMIT 12;


-- Q3. Average month-1 retention for NEW customers (cohorts from Jan 2010 to Nov 2011)
WITH customer_months AS (
    SELECT DISTINCT customer_id, YEAR(invoice_date) * 12 + MONTH(invoice_date) AS month_num
    FROM sales WHERE customer_id IS NOT NULL
),
first_month AS (
    SELECT customer_id, MIN(month_num) AS cohort_num FROM customer_months GROUP BY customer_id
)
SELECT ROUND(100.0 * COUNT(DISTINCT CASE WHEN c.month_num = f.cohort_num + 1 THEN c.customer_id END)
             / COUNT(DISTINCT f.customer_id), 1) AS avg_month1_retention_pct
FROM first_month f
JOIN customer_months c ON c.customer_id = f.customer_id
WHERE f.cohort_num BETWEEN 2010 * 12 + 1 AND 2011 * 12 + 11;


-- Q4. New customers acquired per month
WITH first_purchase AS (
    SELECT customer_id, MIN(invoice_date) AS first_date
    FROM sales WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT DATE_FORMAT(first_date, '%Y-%m') AS first_month, COUNT(*) AS new_customers
FROM first_purchase
GROUP BY DATE_FORMAT(first_date, '%Y-%m')
ORDER BY first_month;
