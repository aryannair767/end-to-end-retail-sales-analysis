# Retail Sales Performance — End-to-End Analytics Project

![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power%20BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![GitHub](https://img.shields.io/badge/GitHub-181717?style=for-the-badge&logo=github&logoColor=white)

---

## Executive Summary

An end-to-end retail analytics pipeline built to demonstrate production-level data skills: SQL-based cleaning and EDA in MySQL, a self-contained Power BI executive dashboard, and a fully documented GitHub repository. The dataset covers **11,971 transactions, $1.55M in total revenue, and 25 unique customers** across two locations and three payment methods from January 2022 to January 2025. Every decision in the pipeline — from null handling to data model design — was made with both data integrity and business interpretability in mind.

---

## Dashboard Preview

![Dashboard Screenshot](dashboard/dashboard_screenshot.png)

---

## Repository Structure

```
retail-sales-analysis/
├── README.md
├── sql/
│   ├── cleaning.sql
│   └── eda.sql
├── data/
│   └── cleaned_retail_sales.csv
└── dashboard/
    └── retail_sales_dashboard.pbix
```

---

## The Pipeline

### Phase 1 — Data Cleaning (`cleaning.sql`)

All cleaning was performed against a **staging table** created as an exact copy of the raw data. No UPDATE or DELETE statement was run against the original table.

```sql
CREATE TABLE staging_retail_stores_sales AS
SELECT * FROM retail_store_sales;
```

![Cleaning SQL Screenshot](sql/cleaning_screenshot.png)

**Cleaning decisions:**

| Issue | Decision |
|---|---|
| NULL Price Per Unit | Mathematically recovered using `Total Spent / Quantity` where both values were present |
| NULL Item (609 rows) | Labelled `Unknown_<Category>` — recovery via Category + Price was tested but found unreliable across 165 of 200 combinations |
| NULL Discount Applied (~33%) | Retained and surfaced as an `Unknown` group — not assumed to be False |
| Failed transactions (NULL Qty + NULL Total Spent) | Deleted after confirming no pattern by category or location |
| Transaction Date stored as text | Cast to proper `DATE` type |
| Price Per Unit, Quantity, Total Spent | Cast to `DECIMAL(10,2)` |

Every UPDATE was followed by a verification query to confirm zero mismatches before proceeding.

---

### Phase 2 — Exploratory Data Analysis (`eda.sql`)

Four core business questions were investigated using MySQL.

![EDA SQL Screenshot](sql/eda_screenshot.png)

**Q1 — Who are the top 10 most valuable customers?**
Customers ranked by total lifetime revenue using `SUM(Total Spent)`. Transaction count included alongside revenue to distinguish high-frequency low-value customers from high-value whales.

**Q2 — Do discounts actually increase average order value?**
`COALESCE` used to handle ~4,000 NULL values in `Discount Applied`, assigning them an `Unknown` label rather than dropping the rows. Three groups compared — Discount, No Discount, Unknown — using `AVG(Total Spent)`.

**Q3 — What are the seasonal revenue patterns?**
`DATE_FORMAT` used to extract Year-Month from Transaction Date, grouping revenue by month and by year to surface annual and seasonal trends across the full 2022–2025 window.

**Q4 — Do payment preferences differ between Online and In-store customers?**
Transactions grouped simultaneously by Payment Method and Location, producing a 3×2 breakdown of average order value across all six combinations.

---

### Phase 3 — Data Visualization (Power BI)

**Data import:** The cleaned staging table was exported from MySQL as a CSV and imported into Power BI in import mode. A live database connection was deliberately avoided so the `.pbix` file is fully self-contained and reviewable without access to the source database.

**Power Query transforms:**

| Column | Transform |
|---|---|
| Transaction Date | Explicitly set to Date type |
| Discount Status | Conditional column: True → Discount, False → No Discount, null → Unknown |
| Price Per Unit / Total Spent | Formatted as Currency |

**Data model:**
A dedicated Date table was created using `CALENDARAUTO()` and marked as the official date table to enable time intelligence functions and ensure correct month ordering in the trend chart. A one-to-many relationship was established between `DateTable[Date]` and `Transaction Date`.

All DAX measures are stored in a blank `_Measures` table (underscore prefix keeps it at the top of the field list).

**DAX measures:**

| Measure | Formula |
|---|---|
| Total Revenue | `SUM('Table'[Total Spent])` |
| Total Transactions | `COUNT('Table'[Transaction ID])` |
| Avg Order Value | `DIVIDE(SUM([Total Spent]), COUNT([Transaction ID]))` |
| Revenue PY | `CALCULATE([Total Revenue], DATEADD(DateTable[Date], -1, YEAR))` |
| YoY Growth % | `DIVIDE([Total Revenue] - [Revenue PY], [Revenue PY])` |
| Discount Rate | % of transactions where Discount Status = Discount |

**Dashboard layout (1280×720, 16:9):**
- Header bar — title, subtitle, three slicers (Year, Payment Type, Location)
- KPI row — Total Revenue, Total Transactions, Avg Order Value, Loyal Customers, Discount Rate (with YoY growth indicators)
- Chart section — Best Selling Categories, Monthly Revenue Trend, Top 10 Customers, Payment Method × Location matrix

**Colour palette:**

| Role | Hex |
|---|---|
| Page background | `#0F1117` |
| Visual / card panels | `#1A1D27` |
| Elevated surface | `#252836` |
| Borders / grid lines | `#2E3347` |
| Primary accent (blue) | `#4F8EF7` |
| Positive / growth | `#34D399` |
| Primary text | `#F8FAFC` |
| Secondary text | `#94A3B8` |

Font: Segoe UI throughout — 18px semibold for titles, 22px semibold for KPI values, 10px regular for axis labels.

---

## Key Findings

> **$1.55M total revenue** generated across 11,971 transactions between January 2022 and January 2025, with an average order value of **$129.65**.

- Revenue grew **1.7% year-over-year**, with total transactions growing at the same rate — suggesting stable volume growth rather than price-driven gains.
- Transactions where a discount was applied carried a **higher average order value** than those without, indicating discounts are applied selectively to larger purchases rather than as a volume driver.
- **One third of all transactions (3,988 rows) have no discount status recorded** — a genuine gap in the source system, not a cleaning artefact. This was surfaced as an Unknown group rather than hidden.
- Online customers paying by **Cash had the highest AOV** at $133.05. Digital Wallet online purchases came in lowest at $128.27 — a narrow but consistent spread across all six payment/location combinations.
- Revenue peaked at **$53K in a single month (early 2022)** and shows a broadly flat trend across 2022–2024, with seasonal oscillation but no sustained upward or downward trajectory.
- Unknown items (labelled `Unknown_<Category>`) account for approximately **5.1% of all rows**. These rows retain valid revenue data and are included in all revenue calculations but excluded from item-level analysis.

---

## Lessons Learned

**A staging table is non-negotiable.**
Running `UPDATE` or `DELETE` directly against raw data is a mistake that cannot be undone. Every destructive operation in this project was performed on a copy.

**Nulls are data.**
The 33% gap in `Discount Applied` tells a story about the source system — likely a logging failure or optional field. Dropping those rows or assuming False would have misrepresented one third of the dataset. Surfacing them as Unknown kept the analysis honest.

**Verify every UPDATE before moving on.**
A verification query after each `UPDATE` is more important than the `UPDATE` itself. Confirming zero mismatches before proceeding is the difference between a clean pipeline and a silent error compounding through every downstream step.

**Mathematical recovery is defensible. Guessing is not.**
Recovering `Price Per Unit = Total Spent / Quantity` from the same row is rigorous. Copying a value from another row based on a partial category match is fabrication. 165 out of 200 Category/Price combinations mapped to more than one item — testing that assumption before rejecting it was the right move.

**Power BI does not inherit MySQL types.**
Column types do not survive a CSV export. Every type — dates, decimals, integers — needs to be explicitly re-set in Power Query. Assuming they carry through is a common mistake that breaks time intelligence silently.

**Import mode is always right for portfolio work.**
A `.pbix` file connected to a live database breaks on any reviewer's machine. Self-contained import mode ensures the file opens and works for anyone who clones the repo.

**COALESCE and Conditional Column solve the same problem at different layers.**
The Unknown label was applied in SQL using `COALESCE` and recreated in Power Query using a Conditional Column. Understanding where in the pipeline to handle a data quality issue — and why — matters as much as fixing it.

---

## Dataset

Source: [Kaggle — Retail Store Sales Dataset](https://www.kaggle.com/datasets/ahmedmohamed2003/retail-store-sales-dirty-for-data-cleaning)

| Attribute | Detail |
|---|---|
| Raw rows | ~12,000+ |
| Cleaned rows | 11,971 |
| Columns | 11 |
| Date range | January 2022 — January 2025 |
| Locations | Online, In-store |
| Payment methods | Cash, Credit Card, Digital Wallet |
| Product categories | 8 |
| Unique customers | 25 |

---

*Retail Sales Analytics Project · Aryan · June 2026*
