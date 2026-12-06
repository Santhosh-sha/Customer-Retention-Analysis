-- =============================================================
-- 02_sales_analysis.sql : revenue trends, products, countries, timing
-- Database: retail_analysis (MySQL 8.0)
-- =============================================================
USE retail_analysis;

-- Q1. Headline KPIs
SELECT
    COUNT(DISTINCT invoice)                          AS total_orders,
    COUNT(DISTINCT customer_id)                      AS registered_customers,
    COUNT(DISTINCT stock_code)                       AS products_sold,
    ROUND(SUM(revenue), 2)                           AS total_revenue,
    ROUND(SUM(revenue) / COUNT(DISTINCT invoice), 2) AS avg_order_value
FROM sales;


-- Q2. Monthly revenue with month-over-month growth (window function: LAG)
--     Note: 2011-12 only runs to 9 Dec, so its growth figure is not meaningful.
WITH monthly AS (
    SELECT DATE_FORMAT(invoice_date, '%Y-%m') AS sales_month,
           SUM(revenue)                       AS revenue,
           COUNT(DISTINCT invoice)            AS orders
    FROM sales
    GROUP BY DATE_FORMAT(invoice_date, '%Y-%m')
)
SELECT sales_month,
       ROUND(revenue, 2)                                                         AS revenue,
       orders,
       ROUND(revenue / orders, 2)                                                AS avg_order_value,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY sales_month))
                   / LAG(revenue) OVER (ORDER BY sales_month), 1)                AS mom_growth_pct
FROM monthly
ORDER BY sales_month;


-- Q3. Year-over-year comparison of the two full 12-month periods (Dec-Nov)
SELECT CASE WHEN invoice_date <  '2010-12-01' THEN 'Dec09-Nov10'
            WHEN invoice_date <  '2011-12-01' THEN 'Dec10-Nov11'
            ELSE 'Dec11 (partial)' END                      AS period,
       ROUND(SUM(revenue), 2)                               AS revenue,
       COUNT(DISTINCT invoice)                              AS orders,
       COUNT(DISTINCT customer_id)                          AS customers,
       ROUND(SUM(revenue) / COUNT(DISTINCT invoice), 2)     AS avg_order_value
FROM sales
GROUP BY period
ORDER BY period;


-- Q4. Top 10 products by revenue, with rank and share of total
WITH product_sales AS (
    SELECT description,
           SUM(revenue)  AS revenue,
           SUM(quantity) AS units
    FROM sales
    GROUP BY description
)
SELECT RANK() OVER (ORDER BY revenue DESC)                     AS revenue_rank,
       description,
       ROUND(revenue, 2)                                       AS revenue,
       units,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 2)        AS revenue_share_pct
FROM product_sales
ORDER BY revenue DESC
LIMIT 10;


-- Q5. Pareto check: how many products make up 80% of revenue? (running total)
WITH product_sales AS (
    SELECT description, SUM(revenue) AS revenue
    FROM sales
    GROUP BY description
),
running AS (
    SELECT description,
           revenue,
           SUM(revenue) OVER (ORDER BY revenue DESC, description
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
               / SUM(revenue) OVER ()                         AS cumulative_share
    FROM product_sales
)
SELECT SUM(CASE WHEN cumulative_share < 0.80 THEN 1 ELSE 0 END) + 1 AS products_for_80pct_revenue,
       COUNT(*)                                                     AS total_products
FROM running;


-- Q6. Revenue by country (top 10) with share of total
SELECT country,
       ROUND(SUM(revenue), 2)                                  AS revenue,
       COUNT(DISTINCT customer_id)                             AS customers,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS revenue_share_pct
FROM sales
GROUP BY country
ORDER BY revenue DESC
LIMIT 10;


-- Q7. Best-selling product in each of the top 5 countries (window function: ROW_NUMBER)
WITH country_product AS (
    SELECT country, description, SUM(revenue) AS revenue,
           ROW_NUMBER() OVER (PARTITION BY country ORDER BY SUM(revenue) DESC) AS rn
    FROM sales
    GROUP BY country, description
),
top_countries AS (
    SELECT country FROM sales GROUP BY country ORDER BY SUM(revenue) DESC LIMIT 5
)
SELECT cp.country, cp.description AS top_product, ROUND(cp.revenue, 2) AS revenue
FROM country_product cp
JOIN top_countries tc ON tc.country = cp.country
WHERE cp.rn = 1
ORDER BY cp.revenue DESC;


-- Q8. Orders by weekday and hour (when should campaigns and staff be scheduled?)
WITH orders AS (
    SELECT invoice, MIN(invoice_date) AS order_time, SUM(revenue) AS order_value
    FROM sales
    GROUP BY invoice
)
SELECT DAYNAME(order_time)          AS weekday,
       COUNT(*)                     AS orders,
       ROUND(SUM(order_value), 2)   AS revenue
FROM orders
GROUP BY DAYNAME(order_time)
ORDER BY orders DESC;

WITH orders AS (
    SELECT invoice, MIN(invoice_date) AS order_time
    FROM sales
    GROUP BY invoice
)
SELECT HOUR(order_time) AS order_hour, COUNT(*) AS orders
FROM orders
GROUP BY HOUR(order_time)
ORDER BY order_hour;


-- Q9. Running total of revenue through 2011 (cumulative sum by month)
WITH monthly AS (
    SELECT DATE_FORMAT(invoice_date, '%Y-%m') AS sales_month, SUM(revenue) AS revenue
    FROM sales
    WHERE invoice_date >= '2011-01-01'
    GROUP BY DATE_FORMAT(invoice_date, '%Y-%m')
)
SELECT sales_month,
       ROUND(revenue, 2)                                   AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY sales_month), 2)  AS cumulative_revenue_2011
FROM monthly
ORDER BY sales_month;


-- Q10. Seasonality: share of revenue in Sep-Nov (full months only, excludes partial Dec 2011)
SELECT ROUND(100.0 * SUM(CASE WHEN MONTH(invoice_date) IN (9, 10, 11) THEN revenue ELSE 0 END)
             / SUM(revenue), 1) AS sep_to_nov_revenue_share_pct
FROM sales
WHERE invoice_date < '2011-12-01';
