-- =====================================================================================
-- SCRIPT 04: AGGREGATE FUNCTIONS AND GROUPING
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Comprehensive demonstration of SQL aggregation functions (COUNT, SUM, AVG, MIN, MAX),
--   GROUP BY multi-dimensional rollups, HAVING filtering, and executive business KPIs.
--   Preserves, expands, and optimizes all aggregation queries from the original project.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. EXECUTIVE KPI SUMMARY METRICS (OVERALL AGGREGATIONS)
-- =====================================================================================

-- Query 1.1: Complete Enterprise KPI Dashboard
-- Calculates Total Revenue, Total Profit, Total Volume, Average Order Value, Average Rating
SELECT 
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT product_name) AS total_distinct_products,
    SUM(quantity) AS total_quantity_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS overall_profit_margin_pct,
    ROUND(AVG(revenue), 2) AS avg_revenue_per_order,
    ROUND(AVG(profit), 2) AS avg_profit_per_order,
    ROUND(AVG(rating), 2) AS enterprise_avg_rating,
    ROUND(AVG(discount), 2) AS overall_avg_discount_pct
FROM sales_data;

-- Query 1.2: Revenue & Profit Range Analysis (Min & Max checks - Original Query Enhanced)
SELECT 
    MIN(revenue) AS min_order_revenue,
    MAX(revenue) AS max_order_revenue,
    MIN(profit) AS min_order_profit,
    MAX(profit) AS max_order_profit,
    MIN(actual_price) AS lowest_item_price,
    MAX(actual_price) AS highest_item_price
FROM sales_data;

-- =====================================================================================
-- 2. DIMENSIONAL GROUP BY ANALYSIS
-- =====================================================================================

-- Query 2.1: Revenue and Profit by Category (Original Query Enhanced)
SELECT 
    category,
    COUNT(*) AS total_orders,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY category
ORDER BY total_revenue DESC;

-- Query 2.2: Profit by Geographic Region (Original Query Enhanced)
SELECT 
    region,
    COUNT(*) AS transaction_count,
    SUM(quantity) AS total_units,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS region_profit_margin_pct
FROM sales_data
GROUP BY region
ORDER BY total_profit DESC;

-- Query 2.3: Sales Performance by Customer Segment (Original Query Enhanced)
SELECT 
    customer_segment,
    COUNT(*) AS order_count,
    SUM(quantity) AS units_purchased,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(AVG(revenue), 2) AS avg_transaction_value
FROM sales_data
GROUP BY customer_segment
ORDER BY total_revenue DESC;

-- Query 2.4: Sales Performance by Sales Channel (Original Query Enhanced)
SELECT 
    sales_channel,
    COUNT(*) AS total_orders,
    ROUND(SUM(revenue), 2) AS channel_revenue,
    ROUND(SUM(profit), 2) AS channel_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS channel_margin_pct
FROM sales_data
GROUP BY sales_channel
ORDER BY channel_revenue DESC;

-- =====================================================================================
-- 3. PRODUCT-LEVEL AGGREGATIONS
-- =====================================================================================

-- Query 3.1: Top 10 Products by Total Revenue (Original Query Enhanced)
SELECT 
    product_name,
    category,
    COUNT(*) AS total_orders_placed,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit
FROM sales_data
GROUP BY product_name, category
ORDER BY total_revenue DESC
LIMIT 10;

-- Query 3.2: Top 10 Products by Total Profit (Original Query Enhanced)
SELECT 
    product_name,
    category,
    SUM(quantity) AS total_units,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY product_name, category
ORDER BY total_profit DESC
LIMIT 10;

-- Query 3.3: Most Sold Products by Volume / Quantity (Original Query Enhanced)
SELECT 
    product_name,
    COUNT(*) AS order_count,
    SUM(quantity) AS total_quantity_sold,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM sales_data
GROUP BY product_name
ORDER BY total_quantity_sold DESC
LIMIT 10;

-- Query 3.4: Highest Rated Products (with rating count threshold for statistical validity)
SELECT 
    product_name,
    category,
    ROUND(AVG(rating), 1) AS avg_rating,
    MAX(rating_count) AS review_count,
    ROUND(SUM(revenue), 2) AS product_revenue
FROM sales_data
WHERE rating IS NOT NULL
GROUP BY product_name, category
HAVING MAX(rating_count) >= 1000
ORDER BY avg_rating DESC, review_count DESC
LIMIT 10;

-- =====================================================================================
-- 4. DISCOUNT ANALYSIS BY CATEGORY
-- =====================================================================================

-- Query 4.1: Average and Maximum Discount by Category (Original Query Enhanced)
SELECT 
    category,
    COUNT(*) AS number_of_sales,
    ROUND(AVG(discount), 2) AS avg_discount_pct,
    ROUND(MIN(discount), 2) AS min_discount_pct,
    ROUND(MAX(discount), 2) AS max_discount_pct
FROM sales_data
GROUP BY category
ORDER BY avg_discount_pct DESC;

-- Query 4.2: Discount Impact on Profit Margin
-- Grouping by discount tiers to evaluate margin erosion
SELECT 
    CASE 
        WHEN discount = 0 THEN '0% Full Price'
        WHEN discount <= 20 THEN '1% - 20% Low'
        WHEN discount <= 50 THEN '21% - 50% Medium'
        ELSE 'Above 50% High Discount'
    END AS discount_tier,
    COUNT(*) AS order_count,
    SUM(quantity) AS total_units,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS realized_margin_pct
FROM sales_data
GROUP BY discount_tier
ORDER BY total_revenue DESC;

-- =====================================================================================
-- 5. FILTERING GROUPS WITH HAVING CLAUSE
-- =====================================================================================

-- Query 5.1: Categories generating more than 20,000,000 in Revenue
-- Explanation: WHERE filters rows before aggregation; HAVING filters aggregated groups.
SELECT 
    category,
    COUNT(*) AS order_volume,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit
FROM sales_data
GROUP BY category
HAVING SUM(revenue) > 20000000
ORDER BY total_revenue DESC;

-- Query 5.2: High-performing products with at least 50 orders and profit margin above 25%
SELECT 
    product_name,
    COUNT(*) AS total_orders,
    SUM(quantity) AS total_units,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY product_name
HAVING COUNT(*) >= 50 
   AND (SUM(profit) / SUM(revenue)) * 100 > 25.00
ORDER BY total_profit DESC
LIMIT 15;

-- Query 5.3: Duplicate Product Detection (Original Query Preserved)
-- Identifies products appearing multiple times across different sales records
SELECT 
    product_name,
    COUNT(*) AS order_occurrences,
    SUM(quantity) AS total_quantity_sold
FROM sales_data
GROUP BY product_name
HAVING COUNT(*) > 1
ORDER BY order_occurrences DESC
LIMIT 10;

-- =====================================================================================
-- 6. MULTI-COLUMN GROUP BY (MATRIX ROLLUPS)
-- =====================================================================================

-- Query 6.1: Revenue and Profit by Region AND Sales Channel
SELECT 
    region,
    sales_channel,
    COUNT(*) AS transaction_count,
    ROUND(SUM(revenue), 2) AS revenue,
    ROUND(SUM(profit), 2) AS profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY region, sales_channel
ORDER BY region, revenue DESC;

-- Query 6.2: Customer Segment performance across Regions
SELECT 
    region,
    customer_segment,
    COUNT(*) AS order_count,
    ROUND(SUM(revenue), 2) AS segment_revenue,
    ROUND(SUM(profit), 2) AS segment_profit
FROM sales_data
GROUP BY region, customer_segment
ORDER BY region, segment_revenue DESC;
