-- =====================================================================================
-- SCRIPT 05: SUBQUERIES (BEGINNER TO ADVANCED)
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Comprehensive mastery of SQL Subqueries across all architectural patterns:
--   Single-Row, Multi-Row (IN, ANY, ALL), Nested, Correlated, EXISTS / NOT EXISTS,
--   Scalar Subqueries in SELECT, Derived Tables in FROM, and Filtering in WHERE.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. SINGLE-ROW SUBQUERIES (Returns exactly 1 row & 1 column)
-- =====================================================================================

-- Question 1: Find individual sales transactions with revenue above the overall average revenue.
-- Explanation: The subquery (SELECT AVG(revenue) FROM sales_data) computes a single scalar value.
SELECT 
    sale_id,
    product_name,
    category,
    revenue,
    (SELECT ROUND(AVG(revenue), 2) FROM sales_data) AS overall_avg_revenue
FROM sales_data
WHERE revenue > (SELECT AVG(revenue) FROM sales_data)
ORDER BY revenue DESC
LIMIT 10;

-- Question 2: Find all sales records for products that have the maximum rating (5.0).
SELECT 
    sale_id,
    product_name,
    category,
    actual_price,
    rating,
    rating_count
FROM sales_data
WHERE rating = (SELECT MAX(rating) FROM sales_data WHERE rating IS NOT NULL)
ORDER BY rating_count DESC
LIMIT 10;

-- Question 3: Find transactions with profit greater than the median or specific percentile benchmark
SELECT 
    sale_id,
    product_name,
    profit
FROM sales_data
WHERE profit = (SELECT MAX(profit) FROM sales_data);

-- =====================================================================================
-- 2. MULTI-ROW SUBQUERIES (IN, ANY, ALL)
-- =====================================================================================

-- Question 4: Find all sales belonging to categories whose total revenue exceeds 50,000,000.
-- Subquery with IN returning a list of qualifying categories
SELECT 
    sale_id,
    product_name,
    category,
    revenue
FROM sales_data
WHERE category IN (
    SELECT category
    FROM sales_data
    GROUP BY category
    HAVING SUM(revenue) > 50000000
)
ORDER BY revenue DESC
LIMIT 15;

-- Question 5: Using > ANY
-- Find transactions whose revenue is greater than ANY order revenue in the 'Offline' channel
-- (i.e. greater than the minimum offline order revenue)
SELECT 
    sale_id,
    product_name,
    sales_channel,
    revenue
FROM sales_data
WHERE revenue > ANY (
    SELECT revenue 
    FROM sales_data 
    WHERE sales_channel = 'Offline'
)
LIMIT 10;

-- Question 6: Using > ALL
-- Find products whose actual price is strictly greater than ALL product prices in 'Accessories'
SELECT 
    product_name,
    category,
    actual_price
FROM sales_data
WHERE actual_price > ALL (
    SELECT actual_price 
    FROM sales_data 
    WHERE category LIKE '%Accessories%'
)
LIMIT 10;

-- =====================================================================================
-- 3. SUBQUERIES IN SELECT CLAUSE (SCALAR SUBQUERIES)
-- =====================================================================================

-- Question 7: Display each product's revenue alongside overall total revenue and percentage contribution
SELECT 
    product_name,
    ROUND(SUM(revenue), 2) AS product_revenue,
    (SELECT ROUND(SUM(revenue), 2) FROM sales_data) AS enterprise_total_revenue,
    ROUND((SUM(revenue) / (SELECT SUM(revenue) FROM sales_data)) * 100, 4) AS revenue_pct_contribution
FROM sales_data
GROUP BY product_name
ORDER BY product_revenue DESC
LIMIT 10;

-- =====================================================================================
-- 4. SUBQUERIES IN FROM CLAUSE (DERIVED TABLES / INLINE VIEWS)
-- =====================================================================================

-- Question 8: Categories with revenue above overall average category revenue.
-- Explanation:
--   Step 1 (Inner Derived Table): Aggregate total revenue per category.
--   Step 2 (Outer Query): Filter categories where revenue > average of all category revenues.
SELECT 
    category_summary.category,
    category_summary.cat_revenue,
    ROUND(benchmark.avg_cat_revenue, 2) AS overall_avg_category_revenue,
    ROUND(category_summary.cat_revenue - benchmark.avg_cat_revenue, 2) AS revenue_above_average
FROM (
    SELECT category, SUM(revenue) AS cat_revenue
    FROM sales_data
    GROUP BY category
) AS category_summary
CROSS JOIN (
    SELECT AVG(cat_revenue) AS avg_cat_revenue
    FROM (
        SELECT category, SUM(revenue) AS cat_revenue
        FROM sales_data
        GROUP BY category
    ) AS inner_cat
) AS benchmark
WHERE category_summary.cat_revenue > benchmark.avg_cat_revenue
ORDER BY category_summary.cat_revenue DESC;

-- Question 9: Derived Table analyzing Region Profit Margins
SELECT 
    region_stats.region,
    region_stats.total_revenue,
    region_stats.total_profit,
    ROUND((region_stats.total_profit / region_stats.total_revenue) * 100, 2) AS profit_margin_pct
FROM (
    SELECT 
        region,
        SUM(revenue) AS total_revenue,
        SUM(profit) AS total_profit
    FROM sales_data
    GROUP BY region
) AS region_stats
ORDER BY profit_margin_pct DESC;

-- =====================================================================================
-- 5. CORRELATED SUBQUERIES (Inner query references outer query row)
-- =====================================================================================

-- Question 10: Find sales transactions where profit is strictly above the average profit OF THEIR OWN CATEGORY.
-- Explanation: The inner query re-executes for each outer row, computing the specific category's average profit.
SELECT 
    s1.sale_id,
    s1.product_name,
    s1.category,
    s1.profit,
    ROUND((SELECT AVG(s2.profit) FROM sales_data s2 WHERE s2.category = s1.category), 2) AS category_avg_profit
FROM sales_data s1
WHERE s1.profit > (
    SELECT AVG(s2.profit)
    FROM sales_data s2
    WHERE s2.category = s1.category
)
ORDER BY s1.category, s1.profit DESC
LIMIT 20;

-- Question 11: Find products with the highest discount within their respective category.
SELECT 
    s1.sale_id,
    s1.product_name,
    s1.category,
    s1.discount
FROM sales_data s1
WHERE s1.discount = (
    SELECT MAX(s2.discount)
    FROM sales_data s2
    WHERE s2.category = s1.category
)
ORDER BY s1.category, s1.discount DESC
LIMIT 20;

-- =====================================================================================
-- 6. SUBQUERIES WITH EXISTS & NOT EXISTS
-- =====================================================================================

-- Question 12: Find categories that HAVE at least one transaction generating profit over 10,000.
-- Explanation: EXISTS stops scanning as soon as the first matching record is found (Short-circuit optimization).
SELECT DISTINCT c.category_name
FROM dim_category c
WHERE EXISTS (
    SELECT 1 
    FROM sales_data s
    WHERE s.category = c.category_name
      AND s.profit > 10000
)
ORDER BY c.category_name
LIMIT 15;

-- Question 13: Find categories in `dim_category` that have NO transactions with negative profit.
-- (Verifies clean data where no negative profits exist)
SELECT c.category_name
FROM dim_category c
WHERE NOT EXISTS (
    SELECT 1
    FROM sales_data s
    WHERE s.category = c.category_name
      AND s.profit < 0
)
LIMIT 15;

-- =====================================================================================
-- 7. NESTED SUBQUERIES (Subquery inside Subquery)
-- =====================================================================================

-- Question 14: Find products in the top-selling category whose revenue exceeds the overall top-selling category's average order revenue.
SELECT 
    sale_id,
    product_name,
    category,
    revenue
FROM sales_data
WHERE category = (
    -- Subquery Level 1: Get the category with highest total revenue
    SELECT category
    FROM sales_data
    GROUP BY category
    ORDER BY SUM(revenue) DESC
    LIMIT 1
)
AND revenue > (
    -- Subquery Level 2: Get the average revenue within that top category
    SELECT AVG(revenue)
    FROM sales_data
    WHERE category = (
        SELECT category
        FROM sales_data
        GROUP BY category
        ORDER BY SUM(revenue) DESC
        LIMIT 1
    )
)
ORDER BY revenue DESC
LIMIT 10;
