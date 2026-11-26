-- =====================================================================================
-- SCRIPT 03: BASIC SQL OPERATIONS
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Comprehensive guide to fundamental SQL operations, query constructs, filtering,
--   sorting, pagination, column aliasing, arithmetic, and basic DML/DDL operations.
--   Preserves and refines all introductory queries from the original project.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. SELECT & SELECT DISTINCT
-- =====================================================================================

-- Query 1.1: Retrieve all columns and rows from the sales dataset (limited for display)
-- Explanation: The asterisk (*) indicates all columns from the specified table.
SELECT * 
FROM sales_data 
LIMIT 10;

-- Query 1.2: Select specific columns with descriptive column aliases
-- Original Query Preserved & Enhanced
SELECT 
    product_name AS Product,
    category AS Category,
    revenue AS Total_Revenue,
    profit AS Total_Profit
FROM sales_data
LIMIT 10;

-- Query 1.3: Retrieve unique categories across all records
-- Explanation: DISTINCT eliminates duplicate values from the output.
SELECT DISTINCT category
FROM sales_data
ORDER BY category ASC;

-- Query 1.4: Retrieve distinct combinations of Region and Sales Channel
SELECT DISTINCT 
    region, 
    sales_channel
FROM sales_data
ORDER BY region, sales_channel;

-- =====================================================================================
-- 2. ARITHMETIC OPERATORS & CALCULATED FIELDS
-- =====================================================================================

-- Query 2.1: Calculate profit margin percentage, unit revenue, and estimated cost price
-- Explanation:
--   - Profit Margin % = (Profit / Revenue) * 100
--   - Unit Revenue = Revenue / Quantity
--   - Estimated Cost Price = Revenue - Profit
SELECT 
    product_name,
    quantity,
    revenue,
    profit,
    ROUND((profit / revenue) * 100, 2) AS profit_margin_pct,
    ROUND(revenue / quantity, 2) AS unit_selling_price,
    ROUND(revenue - profit, 2) AS estimated_cost_of_goods_sold
FROM sales_data
LIMIT 15;

-- Query 2.2: Price comparison between actual listed price and calculated unit selling price
SELECT 
    product_name,
    actual_price,
    discount,
    ROUND(actual_price * (1 - (discount / 100)), 2) AS calculated_discounted_price,
    ROUND(revenue / quantity, 2) AS realized_unit_revenue
FROM sales_data
LIMIT 10;

-- =====================================================================================
-- 3. FILTERING WITH WHERE CLAUSE & LOGICAL OPERATORS (AND, OR, NOT)
-- =====================================================================================

-- Query 3.1: Filter transactions with Revenue greater than 30,000 (Original Query)
SELECT product_name, category, revenue, profit
FROM sales_data
WHERE revenue > 30000;

-- Query 3.2: Combined filtering with AND: High revenue transactions in the 'West' region
SELECT product_name, region, sales_channel, revenue
FROM sales_data
WHERE revenue > 25000 
  AND region = 'West';

-- Query 3.3: Filtering with OR: Online sales OR Marketplace sales
SELECT product_name, sales_channel, customer_segment, revenue
FROM sales_data
WHERE sales_channel = 'Online' 
   OR sales_channel = 'Marketplace'
LIMIT 20;

-- Query 3.4: Filtering with NOT: Exclude 'Consumer' segment transactions
SELECT product_name, customer_segment, revenue, profit
FROM sales_data
WHERE NOT (customer_segment = 'Consumer')
LIMIT 15;

-- Query 3.5: Complex boolean condition with parentheses precedence
-- High profit orders in the East or South regions with discount less than 20%
SELECT product_name, region, discount, profit
FROM sales_data
WHERE (region = 'East' OR region = 'South')
  AND discount < 20.00
  AND profit > 5000
ORDER BY profit DESC
LIMIT 10;

-- =====================================================================================
-- 4. COMPARISON OPERATORS (IN, BETWEEN, LIKE, IS NULL, IS NOT NULL)
-- =====================================================================================

-- Query 4.1: Using IN operator to match multiple discrete categories
SELECT product_name, region, customer_segment, revenue
FROM sales_data
WHERE region IN ('North', 'South')
LIMIT 15;

-- Query 4.2: Using NOT IN operator
SELECT product_name, sales_channel, revenue
FROM sales_data
WHERE sales_channel NOT IN ('Offline')
LIMIT 15;

-- Query 4.3: Using BETWEEN operator for numeric ranges (Inclusive)
-- Find products where Actual_Price is between 1,000 and 5,000
SELECT product_name, actual_price, discount, rating
FROM sales_data
WHERE actual_price BETWEEN 1000.00 AND 5000.00
ORDER BY actual_price ASC
LIMIT 15;

-- Query 4.4: Using LIKE operator for pattern matching (Wildcards % and _)
-- Match any product containing 'Cable' anywhere in the name
SELECT product_name, category, actual_price
FROM sales_data
WHERE product_name LIKE '%Cable%'
LIMIT 10;

-- Match products whose name starts with 'Samsung'
SELECT product_name, category, actual_price, rating
FROM sales_data
WHERE product_name LIKE 'Samsung%'
LIMIT 10;

-- Match categories containing 'Heaters'
SELECT DISTINCT category
FROM sales_data
WHERE category LIKE '%Heaters%';

-- Query 4.5: Using IS NULL to identify records with missing values (e.g. unrated products)
SELECT product_name, actual_price, rating, rating_count
FROM sales_data
WHERE rating IS NULL;

-- Query 4.6: Using IS NOT NULL to identify records with complete ratings
SELECT product_name, actual_price, rating, rating_count
FROM sales_data
WHERE rating IS NOT NULL 
  AND rating_count IS NOT NULL
ORDER BY rating_count DESC
LIMIT 10;

-- =====================================================================================
-- 5. SORTING AND PAGINATION (ORDER BY, LIMIT, OFFSET)
-- =====================================================================================

-- Query 5.1: Sort Revenue from highest to lowest (DESC) - Original Query Enhanced
SELECT product_name, category, revenue, profit
FROM sales_data
ORDER BY revenue DESC
LIMIT 10;

-- Query 5.2: Multi-column sorting: Category ascending, then Revenue descending
SELECT category, product_name, revenue
FROM sales_data
ORDER BY category ASC, revenue DESC
LIMIT 20;

-- Query 5.3: Pagination using LIMIT and OFFSET (Page 1 vs Page 2 of top revenue)
-- Page 1: Top 5 products (Rows 1 - 5)
SELECT sale_id, product_name, revenue
FROM sales_data
ORDER BY revenue DESC
LIMIT 5 OFFSET 0;

-- Page 2: Next 5 products (Rows 6 - 10)
SELECT sale_id, product_name, revenue
FROM sales_data
ORDER BY revenue DESC
LIMIT 5 OFFSET 5;

-- =====================================================================================
-- 6. DML & DDL DEMONSTRATION (CREATE, ALTER, UPDATE, DELETE, TRUNCATE, DROP)
-- Note: Executed on a dedicated scratch table so production data remains intact.
-- =====================================================================================

-- Step 6.1: CREATE temporary practice table
DROP TABLE IF EXISTS practice_basic_ops;
CREATE TABLE practice_basic_ops AS 
SELECT sale_id, product_name, category, actual_price, discount, revenue, profit
FROM sales_data
LIMIT 100;

-- Step 6.2: ALTER TABLE - Add a new calculated audit column
ALTER TABLE practice_basic_ops 
ADD COLUMN audit_flag VARCHAR(20) DEFAULT 'STANDARD';

-- Step 6.3: ALTER TABLE - Modify column definition
ALTER TABLE practice_basic_ops 
MODIFY COLUMN audit_flag VARCHAR(50) NOT NULL DEFAULT 'STANDARD_PROCESSED';

-- Step 6.4: UPDATE - Update rows meeting a specific condition
-- In MySQL Workbench Safe Update Mode, updates require a key in the WHERE clause
UPDATE practice_basic_ops
SET audit_flag = 'HIGH_VALUE_SALE'
WHERE revenue > 20000 AND sale_id > 0;

-- Verify UPDATE
SELECT sale_id, product_name, revenue, audit_flag
FROM practice_basic_ops
WHERE audit_flag = 'HIGH_VALUE_SALE';

-- Step 6.5: DELETE - Remove specific rows based on condition
DELETE FROM practice_basic_ops
WHERE revenue < 1000 AND sale_id > 0;

-- Step 6.6: ALTER TABLE - Drop the added column
ALTER TABLE practice_basic_ops 
DROP COLUMN audit_flag;

-- Step 6.7: TRUNCATE - Empty the table completely while preserving schema structure
TRUNCATE TABLE practice_basic_ops;

-- Check truncated table (Returns 0 rows)
SELECT COUNT(*) AS row_count_after_truncate FROM practice_basic_ops;

-- Step 6.8: DROP - Permanently remove the practice table
DROP TABLE IF EXISTS practice_basic_ops;
