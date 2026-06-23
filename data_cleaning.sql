-- RETAIL STORE SALES - DATA CLEANING
-- Source: retail_store_sales (raw Kaggle retail transactions)
-- Goal: clean up the given dataset, perform EDA
-- and convert the insights into a Power BI dashboard



-- looking at the raw data
SELECT *
FROM retail_store_sales
LIMIT 100;

SELECT DISTINCT `Customer ID`
FROM retail_store_sales
ORDER BY `Customer ID` ASC;

SELECT *
FROM retail_store_sales
ORDER BY `Customer ID` ASC;

-- Checking which rows are missing Quantity or Total Spent
SELECT *
FROM retail_store_sales
WHERE `Total Spent` IS NULL
   OR Quantity IS NULL;

-- Sanity check: does Price Per Unit * Quantity actually equal Total Spent everywhere?
SELECT `Transaction ID`, `Price Per Unit`, Quantity, `Total Spent`
FROM retail_store_sales
WHERE `Price Per Unit` * Quantity != `Total Spent`;

-- How many rows are missing Price Per Unit specifically?
SELECT `Price Per Unit`
FROM retail_store_sales
WHERE `Price Per Unit` IS NULL;

-- Checking if those missing Price Per Unit values can be calculated from the other two columns
SELECT `Price Per Unit`,
       Quantity,
       `Total Spent`,
       (`Total Spent` / Quantity) AS Calc_ppu
FROM retail_store_sales
WHERE `Price Per Unit` IS NULL
  AND Quantity IS NOT NULL
  AND `Total Spent` IS NOT NULL;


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

-- Verify the fix worked
SELECT `Price Per Unit`, Quantity, `Total Spent`
FROM staging_retail_stores_sales
WHERE `Price Per Unit` * Quantity != `Total Spent`;

-- Rows where both Quantity and Total Spent are missing means nothing to calculate
-- Price Per Unit from here, so these get dealt with further down
SELECT `Price Per Unit`, Quantity, `Total Spent`
FROM staging_retail_stores_sales
WHERE Quantity IS NULL
  AND `Total Spent` IS NULL;

-- Fix the date column by converting text into an actual DATE type
UPDATE staging_retail_stores_sales
SET `Transaction Date` = STR_TO_DATE(`Transaction Date`, '%Y-%m-%d')
WHERE `Transaction Date` IS NOT NULL;

ALTER TABLE staging_retail_stores_sales
    MODIFY COLUMN `Transaction Date` DATE;

-- Locking in proper numeric types for the money/quantity columns
ALTER TABLE staging_retail_stores_sales
    MODIFY COLUMN `Price Per Unit` DECIMAL(10, 2),
    MODIFY COLUMN `Quantity` DECIMAL(10, 2),
    MODIFY COLUMN `Total Spent` DECIMAL(10, 2);

-- missing Item values
-- tried to guess Item using Category and Price, same idea that worked for Price
-- Per Unit. Did not work this time. Checked it - 165 out of 200 Category/Price
-- combos match more than one Item. So there is no safe way to know the real item.
-- Using Unknown_Category instead. Keeps the row and its real sales numbers,
-- just admits the item name is not known
UPDATE staging_retail_stores_sales
SET Item = CONCAT('Unknown_', Category)
WHERE Item IS NULL;

-- confirm no Item values are empty anymore
SELECT *
FROM staging_retail_stores_sales
WHERE Item IS NULL;

-- Check whether the failed transactions where there is no Quantity, no Total Spent, cluster
-- around a specific Category or Location before deciding what to do with them
SELECT Category, Location, COUNT(*) AS Failed_Transactions
FROM staging_retail_stores_sales
WHERE Quantity IS NULL
  AND `Total Spent` IS NULL
GROUP BY Category, Location
ORDER BY 1, 2, 3;

-- They're spread out evenly with no obvious pattern, so they're safe to delete
DELETE
FROM staging_retail_stores_sales
WHERE Quantity IS NULL
  AND `Total Spent` IS NULL;

-- Final check: what's the actual date range of the cleaned dataset?
SELECT MIN(`Transaction Date`), MAX(`Transaction Date`)
FROM staging_retail_stores_sales;

