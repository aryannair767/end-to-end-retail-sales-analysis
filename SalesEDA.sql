-- RETAIL STORE SALES - EXPLORATORY DATA ANALYSIS
-- Source: staging_retail_stores_sales (cleaned in cleaning.sql)
-- Answering four business questions:
--   1. Who are our most valuable customers?
--   2. Do discounts actually increase spend? (A/B test)
--   3. What's our best-selling month/season? (Seasonal trend)
--   4. Do in-store and online customers pay differently? (Payment Preferences)



-- 1. top 10 customers by lifetime revenue
SELECT `Customer ID`,
       COUNT(`Transaction ID`)      AS Total_Transactions,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY `Customer ID`
ORDER BY Total_Revenue DESC
LIMIT 10;

-- and the bottom 10 to see the other side of the spectrum
SELECT `Customer ID`,
       COUNT(`Transaction ID`)      AS Total_Transactions,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY `Customer ID`
ORDER BY Total_Revenue ASC
LIMIT 10;

-- 2. Discount analysis, does a discount actually raise average order value?
-- About 4,000 rows have no Discount Applied value at all. This was already missing in the raw dataset.
-- Could just drop those rows, but that throws out a third of the data, so keeping them as their
--  own "Unknown" group instead keeps the comparison honest about what we actually know.
SELECT COALESCE(`Discount Applied`, 'Unknown') AS Discount_Status,
       COUNT(*)                                AS Transaction_Count,
       ROUND(AVG(`Total Spent`), 2)            AS Avg_Order_Value
FROM staging_retail_stores_sales
GROUP BY COALESCE(`Discount Applied`, 'Unknown');

-- 3. Season trends, best-selling month across all years
SELECT DATE_FORMAT(`Transaction Date`, '%Y-%m') AS `Year_Month`,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY `Year_Month`
ORDER BY Total_Revenue DESC;

-- zoomed out to year level
SELECT YEAR(`Transaction Date`) AS Sales_Year,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY Sales_Year
ORDER BY Total_Revenue DESC;

-- 4. PAYMENT PREFERENCES does payment method differ between Online and In-store?
SELECT `Payment Method`,
       Location,
       ROUND(AVG(`Total Spent`), 2) AS Avg_Order_Value
FROM staging_retail_stores_sales
GROUP BY `Payment Method`, Location
ORDER BY Location;

-- best-selling items by location
SELECT Item AS Best_Selling_Item,
       Location,
       ROUND(SUM(`Total Spent`), 2) AS Total_Revenue
FROM staging_retail_stores_sales
GROUP BY Item, Location
ORDER BY Total_Revenue DESC
LIMIT 10;


-- Now that the table is ready, I will select all and export into
-- PowerBI to get started with the dashboard.
SELECT *
FROM staging_retail_stores_sales;