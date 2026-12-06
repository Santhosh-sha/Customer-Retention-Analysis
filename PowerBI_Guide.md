# Power BI Dashboard – Step-by-Step Guide

Build time: about 2–3 hours in **Power BI Desktop** (free, Windows). Target layout: `dashboard_preview_page1.png` and `dashboard_preview_page2.png` in this folder. When finished, save the file as `powerbi/Customer_Retention_Dashboard.pbix`.

---

## 1. Load the data

**Home → Get Data → Text/CSV**, and load these files from `data/clean/`:

| File | What it is | Rows |
|---|---|---|
| `sales_clean.csv` | One row per product line sold (main fact table) | ~1.0M |
| `customers_rfm.csv` | One row per registered customer, with RFM scores and segment | 5,852 |
| `cohort_retention.csv` | Retention % by first-purchase month and month index | ~300 |

Click **Transform Data** before loading and fix these in Power Query:

- **sales_clean**: set `InvoiceDate` to *Date/Time*, `Price` and `Revenue` to *Decimal Number*, `CustomerID` to *Whole Number*. Add a column: **Add Column → Custom Column**, name `OrderDate`, formula `= Date.From([InvoiceDate])`, type *Date*.
- **customers_rfm**: `CustomerID` *Whole Number*; `FirstPurchase` and `LastPurchase` *Date/Time*; `Monetary` *Decimal*.
- **cohort_retention**: `RetentionRate` *Percentage*; `MonthIndex` *Whole Number*.

Then **Close & Apply**.

## 2. Create a Date table

**Modeling → New Table**:

```DAX
Date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2009, 12, 1 ), DATE ( 2011, 12, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month Number", MONTH ( [Date] ),
    "Month", FORMAT ( [Date], "MMM" ),
    "Year-Month", FORMAT ( [Date], "YYYY-MM" ),
    "Weekday", FORMAT ( [Date], "dddd" ),
    "Weekday Number", WEEKDAY ( [Date], 2 )
)
```

Select the table → **Table tools → Mark as date table** → choose `Date`.
Sort `Month` by `Month Number` and `Weekday` by `Weekday Number` (select the column → *Sort by column*).

## 3. Relationships (Model view)

| From | To | Type |
|---|---|---|
| `Date[Date]` | `sales_clean[OrderDate]` | One-to-many, single direction |
| `customers_rfm[CustomerID]` | `sales_clean[CustomerID]` | One-to-many, single direction |

`cohort_retention` stays on its own (no relationship needed).

## 4. Measures

Create a blank table to hold measures (**Home → Enter Data**, name it `_Measures`), then add each with **New Measure**:

```DAX
Total Revenue = SUM ( sales_clean[Revenue] )

Total Orders = DISTINCTCOUNT ( sales_clean[Invoice] )

Active Customers = DISTINCTCOUNT ( sales_clean[CustomerID] )

Avg Order Value = DIVIDE ( [Total Revenue], [Total Orders] )

Revenue Prev Month = CALCULATE ( [Total Revenue], DATEADD ( 'Date'[Date], -1, MONTH ) )

MoM Growth % = DIVIDE ( [Total Revenue] - [Revenue Prev Month], [Revenue Prev Month] )

Revenue Last Year = CALCULATE ( [Total Revenue], SAMEPERIODLASTYEAR ( 'Date'[Date] ) )

YoY Growth % = DIVIDE ( [Total Revenue] - [Revenue Last Year], [Revenue Last Year] )

Customers (RFM) = COUNTROWS ( customers_rfm )

Customer Share % =
DIVIDE ( [Customers (RFM)], CALCULATE ( [Customers (RFM)], ALL ( customers_rfm[Segment] ) ) )

Segment Revenue = SUM ( customers_rfm[Monetary] )

Segment Revenue Share % =
DIVIDE ( [Segment Revenue], CALCULATE ( [Segment Revenue], ALL ( customers_rfm[Segment] ) ) )

Champions Revenue Share % =
CALCULATE ( [Segment Revenue Share %], customers_rfm[Segment] = "Champions" )

At-Risk Customers =
CALCULATE ( [Customers (RFM)], customers_rfm[Segment] = "At Risk (high value)" )

At-Risk Past Revenue =
CALCULATE ( [Segment Revenue], customers_rfm[Segment] = "At Risk (high value)" )

Month-1 Retention (new customers) =
CALCULATE (
    DIVIDE (
        SUMX ( cohort_retention, cohort_retention[RetentionRate] * cohort_retention[CohortSize] ),
        SUM ( cohort_retention[CohortSize] )
    ),
    cohort_retention[MonthIndex] = 1,
    cohort_retention[CohortMonth] <> "2009-12"
)
```

Format: revenue measures as *Currency £ English (United Kingdom)*, 0 decimals; % measures as *Percentage*, 1 decimal.
**Check:** `Total Revenue` should show **£19,359,224** and `Month-1 Retention (new customers)` about **20.7%**.

## 5. Page 1 – Sales Overview

| Visual | Fields |
|---|---|
| 4 × **Card** (top row) | Total Revenue · Total Orders · Avg Order Value · Active Customers |
| **Clustered column chart** (full width) | X: `Date[Year-Month]` · Y: Total Revenue. Optional line: MoM Growth % (use *Line and clustered column chart*) |
| **Bar chart** – top products | Y: `sales_clean[Description]` · X: Total Revenue · Filter pane: *Top N = 10* by Total Revenue |
| **Bar chart** – countries | Y: `sales_clean[Country]` · X: Total Revenue · Top N = 8 |
| **Column chart** – weekday | X: `Date[Weekday]` · Y: Total Orders |
| **Slicers** | `Date[Year]`, `sales_clean[Country]` (dropdown) |

## 6. Page 2 – Customer Segments

| Visual | Fields |
|---|---|
| 3 × **Card** | Champions Revenue Share % · At-Risk Customers · At-Risk Past Revenue |
| **Clustered bar chart** | Y: `customers_rfm[Segment]` · X: Customer Share % and Segment Revenue Share % |
| **Scatter chart** | X: `Recency` · Y: `Monetary` (Don't summarize; set Y-axis to *Log* scale) · Legend: `Segment` · Details: `CustomerID` |
| **Table** – win-back list | `CustomerID`, `Country`, `Recency`, `Frequency`, `Monetary` · Filter: Segment = "At Risk (high value)" · sort by Monetary descending |
| **Slicer** | `customers_rfm[Segment]`, `customers_rfm[Country]` |

## 7. Page 3 – Retention

| Visual | Fields |
|---|---|
| **Card** | Month-1 Retention (new customers) |
| **Matrix** – cohort table | Rows: `CohortMonth` · Columns: `MonthIndex` · Values: `RetentionRate` (Sum). Format → *Cell elements → Background color* → gradient white → dark blue. Filter `MonthIndex` ≤ 12 |
| **Column chart** – new customers | X: `CohortMonth` · Y: `CohortSize` (Max) |

## 8. Finishing touches

- Same colour theme on every page (View → Themes, or blue `#1F5FA8` + grey `#9AA5B1`).
- A title text box on each page, and a one-line insight under each chart (e.g. "Champions = 25% of customers, 70% of revenue").
- Take a screenshot of each page for the GitHub README (`images/powerbi_page1.png`, etc.).
