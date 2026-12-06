# Customer Segmentation & Retention Analysis – Online Retail (UK)

End-to-end data analysis of **1.07 million real transactions** from a UK online gift retailer (Dec 2009 – Dec 2011): data cleaning in **Python**, analysis in **SQL (MySQL)**, customer segmentation with **RFM**, **cohort retention** analysis, and an interactive **Power BI** dashboard.

![Dashboard preview](dashboard_preview_page1.png)
![Dashboard preview](dashboard_preview_page2.png)

## Business questions
1. How is revenue trending, and where does it come from (months, products, countries)?
2. Who are the most valuable customers, and who is at risk of leaving?
3. How many new customers come back after their first purchase?

## Dataset
- **Source:** [UCI Machine Learning Repository – Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii) (Chen, 2019)
- **Size:** 1,067,371 rows across two Excel sheets; 8 columns (Invoice, StockCode, Description, Quantity, InvoiceDate, Price in GBP, Customer ID, Country)
- The raw file is not stored in this repository. Download it and place it at `data/raw/online_retail_II.xlsx`.

## Tools
Python (Pandas, NumPy, Matplotlib) · Jupyter Notebook · MySQL 8 (CTEs, window functions) · Power BI (Power Query, DAX)

## Data cleaning (notebook 01)
| Step | Rows removed |
|---|---|
| Exact duplicates (incl. 1–9 Dec 2010, which appears in both sheets) | 34,335 |
| Cancelled invoices (moved to a separate table for analysis) | 19,104 |
| Bad-debt adjustments | 6 |
| Non-product codes (postage, bank charges, fees, test items, vouchers) | 4,625 |
| Zero/negative quantity | 3,392 |
| Zero/negative price | 2,571 |
| Huge orders cancelled within 20 minutes (e.g. 80,995 paper birdies, £168k) | 3 |
| **Clean rows** | **1,003,335** |

Rows without a Customer ID (23% of rows, likely guest checkouts) are **kept** for revenue analysis but excluded from customer-level analysis.

## Key findings
| # | Finding |
|---|---|
| 1 | **Revenue is flat:** £9.40M → £9.52M year over year (**+1.3%**). Orders fell 4.0%, but average order value rose 5.5% (£476 → £502). |
| 2 | **Strong seasonality:** September–November brings **36.9%** of annual revenue; November is the peak month (~£1.4M) in both years. |
| 3 | **Concentrated revenue:** RFM **Champions are 25% of customers but 70% of revenue**; the top 20% of customers produce 76.8% of revenue. |
| 4 | **£1.04M of past revenue at risk:** 359 high-value customers (avg 7.6 orders) have not ordered in ~343 days. |
| 5 | **Weak new-customer retention:** only **20.7%** of new customers buy again in their second month, and ~18% are still active after a year. |
| 6 | **Concentration elsewhere too:** UK = 85% of revenue; 22% of products (1,188 of 5,334) generate 80% of revenue; almost no orders on Saturdays; cancellations = 3.6% of gross order value. |

## Recommendations
1. **Win back the 359 high-value at-risk customers** with a personal offer, starting with the top 20 by past spend (list in `03_customer_rfm.sql`, Q3).
2. **Protect Champions** with early access to the autumn range before the Sep–Nov peak.
3. **Lift second purchases** with a follow-up offer within 30 days of a customer's first order. Moving month-1 retention from 21% to 25% means 4 more repeat buyers for every 100 new customers.
4. **Plan stock for the top ~1,200 products** before September, when demand peaks.

Full write-up: [`Business_Summary.md`](Business_Summary.md)

## Files in this repository
| File | What it does |
|---|---|
| `01_data_cleaning.ipynb` | Loads both Excel sheets, removes duplicates, cancellations, non-product codes and invalid rows |
| `02_analysis.ipynb` | Sales trends, RFM segmentation, cohort retention, charts |
| `01_create_and_load.sql` | Creates the MySQL table and loads the cleaned CSV |
| `02_sales_analysis.sql` | Trends, MoM growth (LAG), top products (RANK), Pareto, countries |
| `03_customer_rfm.sql` | RFM scoring with NTILE + customer segments |
| `04_cohort_retention.sql` | Cohort matrix and retention rates |
| `Customer_retention_Dashboard.pbix` | Power BI dashboard (Sales Overview, Customer Segments) |
| `PowerBI_Guide.md` | Data model, DAX measures and page layout |
| `Business_Summary.md` | Findings and recommendations |

## How to run
1. `pip install -r requirements.txt`
2. Download the raw Excel file to `data/raw/online_retail_II.xlsx`, then run `01_data_cleaning.ipynb` and `02_analysis.ipynb`.
3. MySQL: edit the file path in `01_create_and_load.sql`, run it, then run scripts 02–04.
4. Power BI: open `Customer_retention_Dashboard.pbix`, or rebuild it with `PowerBI_Guide.md`.

## Charts
| | |
|---|---|
| ![Monthly revenue](01_monthly_revenue.png) | ![RFM segments](04_rfm_segments.png) |
| ![Top products](02_top_products.png) | ![Cohort retention](05_cohort_retention.png) |
