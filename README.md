<div align="center">

# Retail Sales Performance
### End-to-End Analytics Pipeline

An end-to-end retail analytics pipeline built to demonstrate production-level data skills: SQL-based cleaning and EDA in MySQL, a self-contained Power BI executive dashboard, and a fully documented GitHub repository. 

![MySQL](https://img.shields.io/badge/SQL-MySQL-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Dashboard-Power%20BI-F2C811?style=flat-square&logo=powerbi&logoColor=black)

**[Core Findings](#business-insights)** · **[SQL Architecture](#core-sql--data-cleaning)** · **[Dashboard & DAX](#dashboard--dax-measures)** · **[Technical Takeaways](#technical-takeaways)**

</div>

---

## Contents

- [The Bottom Line](#the-bottom-line)
- [Business Insights](#business-insights)
- [How It Was Built (Data Architecture)](#how-it-was-built-data-architecture)
- [Core SQL & Data Cleaning](#core-sql--data-cleaning)
- [Dashboard & DAX Measures](#dashboard--dax-measures)
- [Technical Takeaways](#technical-takeaways)
- [Repository & Dataset](#repository--dataset)
- [Connect](#connect)

---

## The Bottom Line

> **$1.55M total revenue** generated across 11,971 transactions between January 2022 and January 2025, with an average order value of **$129.65**.

| Historical Snapshot | Value |
|---|---|
| Total Revenue | $1.55M |
| Total Transactions | 11,971 |
| Average Order Value | $129.65 |
| Unique Customers | 25 |

*Every decision in the pipeline — from null handling to data model design — was made with both data integrity and business interpretability in mind.*

---

## Business Insights

### Revenue & Growth
* **Stable volume over price:** Revenue grew **1.7% year-over-year**, with total transactions growing at the same rate — suggesting stable volume growth rather than price-driven gains.
* **Flat seasonal trajectory:** Revenue peaked at **$53K in a single month (early 2022)** and shows a broadly flat trend across 2022–2024, with seasonal oscillation but no sustained upward or downward trajectory.

### Customer Behavior & Payments
* **Discounts drive larger purchases:** Transactions where a discount was applied carried a **higher average order value** than those without, indicating discounts are applied selectively to larger purchases rather than as a volume driver.
* **Cash is king for online AOV:** Online customers paying by **Cash had the highest AOV** at $133.05. Digital Wallet online purchases came in lowest at $128.27 — a narrow but consistent spread across all six payment/location combinations.

### Data Integrity & Reporting
* **The "Unknown" discount gap:** **One third of all transactions (3,988 rows) have no discount status recorded** — a genuine gap in the source system, not a cleaning artefact. This was surfaced as an Unknown group rather than hidden.
* **Recovering partial records:** Unknown items (labelled `Unknown_<Category>`) account for approximately **5.1% of all rows**. These rows retain valid revenue data and are included in all revenue calculations but excluded from item-level analysis.

---

## How It Was Built (Data Architecture)

This project takes a database-first approach, prioritizing raw data integrity and careful missing-data handling before any visualization takes place.

| Stage | Tool | What Happened |
|---|---|---|
| **Data Cleaning** | MySQL | Created a staging table to protect raw data. Handled NULLs mathematically or via distinct "Unknown" groups, and cast correct data types. |
| **EDA** | MySQL | Investigated 4 core business questions regarding customer lifetime value, discount impact, seasonality, and payment preferences. |
| **Data Import & Transform** | Power Query | Exported cleaned data to CSV and imported to Power BI. Re-established data types and applied conditional columns. |
| **Data Modeling & DAX** | Power BI | Built a centralized `_Measures` table housing DAX calculations for revenue, AOV, and YoY growth. |
| **Executive Reporting** | Power BI | Built a self-contained, single-page dashboard highlighting sales performance and transactional trends. |

---

## Core SQL & Data Cleaning

All cleaning was performed against a **staging table** created as an exact copy of the raw data. No `UPDATE` or `DELETE` statement was run against the original table.

**Key Cleaning Decisions:**
* **NULL Price Per Unit:** Mathematically recovered using `Total Spent / Quantity` where both values were present.
* **NULL Item (609 rows):** Labelled `Unknown_<Category>` — recovery via Category + Price was tested but found unreliable across 165 of 200 combinations.
* **NULL Discount Applied (~33%):** Retained and surfaced as an `Unknown` group — not assumed to be False.
* **Failed transactions:** Deleted (NULL Qty + NULL Total Spent) after confirming no pattern by category or location.

```sql
-- Creating a staging table so the raw table stays untouched.
CREATE TABLE staging_retail_stores_sales AS
SELECT *
FROM retail_store_sales;

-- Recovering the Price Per Unit colunm by using Total Spent / Quantity.
UPDATE staging_retail_stores_sales
SET `Price Per Unit` = (`Total Spent` / Quantity)
WHERE `Price Per Unit` IS NULL
  AND Quantity IS NOT NULL
  AND `Total Spent` IS NOT NULL;

```

### Exploratory Data Analysis

Four core business questions were investigated using MySQL, exploring customer value, discount impacts, seasonal trends, and payment preferences.

```sql
-- Q2. Discount analysis, does a discount actually raise average order value?
-- About 4,000 rows have no Discount Applied value at all. Keeping them as their
-- own "Unknown" group instead keeps the comparison honest about what we actually know.
SELECT COALESCE(`Discount Applied`, 'Unknown') AS Discount_Status,
       COUNT(*)                                AS Transaction_Count,
       ROUND(AVG(`Total Spent`), 2)            AS Avg_Order_Value
FROM staging_retail_stores_sales
GROUP BY COALESCE(`Discount Applied`, 'Unknown');

-- Q3. Season trends, best-selling month across all years
SELECT DATE_FORMAT(`Transaction Date`, '%Y-%m') AS `Year_Month`,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY `Year_Month`
ORDER BY Total_Revenue DESC;

```

---

## Dashboard & DAX Measures

The cleaned staging table was exported from MySQL as a CSV and imported into Power BI in import mode. A live database connection was deliberately avoided so the `.pbix` file is fully self-contained and reviewable without access to the source database.

All DAX measures are stored in a blank `_Measures` table (underscore prefix keeps it at the top of the field list).

| Measure | Formula |
| --- | --- |
| Total Revenue | `SUM('Table'[Total Spent])` |
| Total Transactions | `COUNT('Table'[Transaction ID])` |
| Avg Order Value | `DIVIDE(SUM([Total Spent]), COUNT([Transaction ID]))` |
| Revenue PY | `CALCULATE([Total Revenue], DATEADD(DateTable[Date], -1, YEAR))` |
| YoY Growth % | `DIVIDE([Total Revenue] - [Revenue PY], [Revenue PY])` |
| Discount Rate | % of transactions where Discount Status = Discount |

---

## Technical Takeaways

* **Preserving raw data integrity:** I learned quickly that running `UPDATE` or `DELETE` statements on raw data is a huge risk. Creating a staging table was a simple but crucial step to ensure I always had the original dataset to fall back on if a query didn't execute as expected.
* **Contextualizing missing data:** With 33% of the `Discount Applied` column missing, dropping the rows or assuming them as `False` would have skewed the analysis. Surfacing them as an `Unknown` category allowed me to keep the dataset intact while highlighting a potential logging gap in the source system.
* **Validating transformations:** Running verification queries immediately after an `UPDATE` helped catch mismatches early. It reinforced the importance of checking work at each step rather than waiting until the end of the pipeline to find an error.
* **Calculated recovery vs. assumptions:** I was able to accurately recover missing `Price Per Unit` values using the existing `Total Spent` and `Quantity` data. However, I chose not to guess missing item names based on partial category matches, as the data showed too much overlap. Keeping the data accurate was a higher priority than filling every blank.
* **Re-establishing data types:** Exporting data via CSV strips away the SQL data types. I had to explicitly redefine dates, decimals, and integers in Power Query to ensure time intelligence functions and DAX measures worked properly.
* **Optimizing for accessibility:** To make this project easily reviewable, I used Import mode in Power BI. This keeps the `.pbix` file self-contained, ensuring anyone checking out the repository can interact with the dashboard without needing access to my local database.
* **Handling logic across the stack:** I used SQL's `COALESCE` function and Power Query's Conditional Columns to handle the same `Unknown` labeling task at different stages. It was a great practical exercise in deciding whether to handle data cleaning at the database level or the visualization layer.

---

## Repository & Dataset

**Repository Structure**

```text
retail-sales-analysis/
├── README.md
├── sql/
│   ├── data_cleaning.sql
│   └── SalesEDA.sql
├── data/
│   └── retail_store_sales.csv
└── dashboard/
    └── retail_sales_dashboard.pbix

```

**Dataset Source:** [Kaggle — Retail Store Sales Dataset](https://www.kaggle.com/datasets/ahmedmohamed2003/retail-store-sales-dirty-for-data-cleaning)

| Attribute | Detail |
| --- | --- |
| Raw rows | ~12,000+ |
| Cleaned rows | 11,971 |
| Columns | 11 |
| Date range | January 2022 — January 2025 |
| Locations | Online, In-store |
| Payment methods | Cash, Credit Card, Digital Wallet |
| Product categories | 8 |
| Unique customers | 25 |

---
## Connect <a name="connect"></a>

<div align="center">

[![Email](https://img.shields.io/badge/Email-D14836?style=flat-square&logo=gmail&logoColor=white)](mailto:aryannair767@gmail.com)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/aryannair767/)
[![Portfolio](https://img.shields.io/badge/Portfolio-000000?style=flat-square&logo=googlechrome&logoColor=white)](https://aryannair767.github.io/)

Built by **Aryan Nair** · *June 2026*

</div>
