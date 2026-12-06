-- =============================================================
-- 03_customer_rfm.sql : RFM segmentation of registered customers
-- Recency  = days since last purchase (snapshot = 2011-12-10, the day after the last sale)
-- Frequency = number of distinct orders
-- Monetary  = total spend
-- Each scored 1-5 with NTILE (quintiles). Database: retail_analysis (MySQL 8.0)
-- Note: NTILE breaks ties a little differently from pandas qcut, so segment
--       counts can differ from the notebook by a handful of customers.
-- =============================================================
USE retail_analysis;

DROP TABLE IF EXISTS customer_rfm;
CREATE TABLE customer_rfm
WITH base AS (
    SELECT customer_id,
           DATEDIFF('2011-12-10', DATE(MAX(invoice_date))) AS recency_days,
           COUNT(DISTINCT invoice)                         AS frequency,
           SUM(revenue)                                    AS monetary
    FROM sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
scored AS (
    SELECT customer_id, recency_days, frequency, monetary,
           6 - NTILE(5) OVER (ORDER BY recency_days, customer_id) AS r_score,  -- recent = 5
           NTILE(5) OVER (ORDER BY frequency, customer_id)        AS f_score,
           NTILE(5) OVER (ORDER BY monetary, customer_id)         AS m_score
    FROM base
)
SELECT customer_id, recency_days, frequency, ROUND(monetary, 2) AS monetary,
       r_score, f_score, m_score,
       CONCAT(r_score, f_score, m_score) AS rfm_code,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
           WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal Customers'
           WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
           WHEN r_score =  3 AND f_score <= 2 THEN 'Need Attention'
           WHEN r_score <= 2 AND f_score >= 4 THEN 'At Risk (high value)'
           WHEN r_score <= 2 AND f_score =  3 THEN 'At Risk'
           WHEN r_score =  2 AND f_score <= 2 THEN 'Hibernating'
           ELSE 'Lost'
       END AS segment
FROM scored;


-- Q1. Segment summary: size, behaviour and share of revenue
SELECT segment,
       COUNT(*)                                                   AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)         AS customer_share_pct,
       ROUND(AVG(recency_days), 0)                                AS avg_recency_days,
       ROUND(AVG(frequency), 1)                                   AS avg_orders,
       ROUND(AVG(monetary), 2)                                    AS avg_spend,
       ROUND(SUM(monetary), 2)                                    AS total_revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS revenue_share_pct
FROM customer_rfm
GROUP BY segment
ORDER BY total_revenue DESC;


-- Q2. Revenue concentration: share of revenue from the top 20% of customers
WITH ranked AS (
    SELECT monetary, NTILE(5) OVER (ORDER BY monetary DESC) AS spend_quintile
    FROM customer_rfm
)
SELECT ROUND(100.0 * SUM(CASE WHEN spend_quintile = 1 THEN monetary ELSE 0 END)
             / SUM(monetary), 1) AS top_20pct_customers_revenue_share
FROM ranked;


-- Q3. Win-back list: high-value customers at risk, most valuable first
SELECT customer_id, recency_days, frequency, monetary, rfm_code
FROM customer_rfm
WHERE segment = 'At Risk (high value)'
ORDER BY monetary DESC
LIMIT 20;


-- Q4. Repeat purchase rate: % of customers with more than one order
SELECT ROUND(100.0 * SUM(CASE WHEN frequency > 1 THEN 1 ELSE 0 END) / COUNT(*), 1) AS repeat_customer_pct
FROM customer_rfm;
