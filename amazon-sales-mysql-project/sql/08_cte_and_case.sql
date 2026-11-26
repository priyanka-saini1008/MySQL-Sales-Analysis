-- =====================================================================================
-- SCRIPT 08: COMMON TABLE EXPRESSIONS (CTEs) & CONDITIONAL LOGIC
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Mastery of Advanced MySQL 8.0 features:
--     - Non-recursive CTEs (Single & Multi-CTE chaining)
--     - Recursive CTEs (Sequence generation & Tiered pricing hierarchy)
--     - Conditional logic: CASE WHEN, IF(), IFNULL(), COALESCE(), NULLIF()
--     - Explicit data type conversion: CAST() and CONVERT()
--     - Scalar String and Numeric utility functions
--     - SET operators: UNION vs UNION ALL
--     - Date & Time function demonstrations
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. COMMON TABLE EXPRESSIONS (CTEs)
-- =====================================================================================

-- Example 1.1: Multi-CTE Chaining
-- Pipeline: Step 1 (Aggregate Category Revenue) -> Step 2 (Calculate Benchmark) -> Step 3 (Filter)
WITH category_performance AS (
    SELECT 
        category,
        COUNT(*) AS total_transactions,
        ROUND(SUM(revenue), 2) AS category_revenue,
        ROUND(SUM(profit), 2) AS category_profit
    FROM sales_data
    GROUP BY category
),
category_benchmark AS (
    SELECT 
        AVG(category_revenue) AS benchmark_avg_rev,
        AVG(category_profit) AS benchmark_avg_profit
    FROM category_performance
)
SELECT 
    cp.category,
    cp.category_revenue,
    ROUND(cb.benchmark_avg_rev, 2) AS enterprise_category_avg_revenue,
    ROUND(cp.category_revenue - cb.benchmark_avg_rev, 2) AS revenue_variance,
    CASE 
        WHEN cp.category_revenue >= cb.benchmark_avg_rev THEN 'Above Average Category'
        ELSE 'Below Average Category'
    END AS category_performance_flag
FROM category_performance cp
CROSS JOIN category_benchmark cb
ORDER BY cp.category_revenue DESC;

-- Example 1.2: Recursive CTE (Sequence & Tier Generator)
-- Demonstrates MySQL 8.0 Recursive CTE syntax: Anchor Member UNION ALL Recursive Member
WITH RECURSIVE discount_bracket_generator AS (
    -- Anchor Member: Starting tier at 0%
    SELECT 0 AS min_discount, 10 AS max_discount, 1 AS tier_level
    UNION ALL
    -- Recursive Member: Increment by 10% up to 100%
    SELECT min_discount + 10, max_discount + 10, tier_level + 1
    FROM discount_bracket_generator
    WHERE max_discount < 100
)
SELECT 
    tier_level,
    CONCAT(min_discount, '% - ', max_discount, '%') AS discount_bracket
FROM discount_bracket_generator;

-- =====================================================================================
-- 2. CONDITIONAL FUNCTIONS: CASE WHEN, IF(), IFNULL(), COALESCE(), NULLIF()
-- =====================================================================================

-- Example 2.1: Searched CASE WHEN - Multi-condition Rating & Profitability Classification
SELECT 
    product_name,
    actual_price,
    rating,
    profit,
    CASE 
        WHEN rating >= 4.5 THEN 'Elite High-Rated Product'
        WHEN rating >= 4.0 THEN 'Above Average Product'
        WHEN rating >= 3.0 THEN 'Average Rated Product'
        WHEN rating IS NULL THEN 'Unrated Product'
        ELSE 'Low Rated Product'
    END AS product_rating_tier,
    CASE 
        WHEN profit > 5000 THEN 'High Margin Driver'
        WHEN profit > 1000 THEN 'Moderate Margin Driver'
        WHEN profit > 0 THEN 'Low Margin Driver'
        ELSE 'Breakeven / Negative'
    END AS profitability_segment
FROM sales_data
LIMIT 15;

-- Example 2.2: MySQL IF() Function (Inline ternary logic)
-- Syntax: IF(condition, value_if_true, value_if_false)
SELECT 
    product_name,
    sales_channel,
    revenue,
    IF(sales_channel = 'Online', 'Direct Digital Sale', 'Indirect Sale') AS channel_nature,
    IF(revenue > 15000, 'Priority High Revenue Order', 'Standard Order') AS revenue_priority
FROM sales_data
LIMIT 15;

-- Example 2.3: IFNULL() vs COALESCE() vs NULLIF()
-- Demonstrates NULL sanitization and conditional zero-division guarding
SELECT 
    product_name,
    rating,
    rating_count,
    -- IFNULL: 2-argument fallback
    IFNULL(rating, 0.0) AS sanitized_rating_ifnull,
    -- COALESCE: Multi-argument first non-null fallback
    COALESCE(rating_count, 0) AS sanitized_review_count_coalesce,
    -- NULLIF: Returns NULL if both arguments are equal (guards against division by zero)
    NULLIF(quantity, 0) AS safe_quantity_divisor,
    ROUND(revenue / NULLIF(quantity, 0), 2) AS safe_unit_price
FROM sales_data
WHERE rating IS NULL OR rating_count IS NULL
LIMIT 15;

-- =====================================================================================
-- 3. EXPLICIT TYPE CASTING: CAST() & CONVERT()
-- =====================================================================================

-- Example 3.1: Converting data types explicitly
SELECT 
    product_name,
    actual_price,
    -- CAST to integer (SIGNED)
    CAST(actual_price AS SIGNED) AS price_integer_part,
    -- CAST to char with string formatting
    CONCAT('INR ', CAST(actual_price AS CHAR)) AS formatted_price_string,
    -- CONVERT syntax
    CONVERT(revenue, CHAR) AS revenue_as_char
FROM sales_data
LIMIT 10;

-- =====================================================================================
-- 4. SCALAR STRING & NUMERIC FUNCTIONS
-- =====================================================================================

-- Example 4.1: String Manipulation Functions
SELECT 
    product_name,
    -- UPPER and LOWER
    UPPER(region) AS uppercase_region,
    LOWER(sales_channel) AS lowercase_channel,
    -- LENGTH and CHAR_LENGTH
    CHAR_LENGTH(product_name) AS product_name_char_len,
    -- SUBSTRING_INDEX: Extract the primary root category before the first delimiter '|'
    SUBSTRING_INDEX(category, '|', 1) AS primary_department,
    -- SUBSTRING_INDEX: Extract the deepest sub-category after the last delimiter '|'
    SUBSTRING_INDEX(category, '|', -1) AS deepest_subcategory,
    -- CONCAT and TRIM
    CONCAT(TRIM(region), ' - ', TRIM(sales_channel)) AS operational_path
FROM sales_data
LIMIT 15;

-- Example 4.2: Numeric Functions
SELECT 
    revenue,
    profit,
    ROUND(profit, 1) AS rounded_profit_1dec,
    FLOOR(profit) AS floor_profit,
    CEILING(profit) AS ceiling_profit,
    ABS(profit) AS absolute_profit,
    MOD(quantity, 2) AS is_odd_quantity
FROM sales_data
LIMIT 10;

-- =====================================================================================
-- 5. SET OPERATORS: UNION VS UNION ALL
-- =====================================================================================
-- Explanation:
--   - UNION ALL: Concatenates result sets without deduplication (High performance).
--   - UNION: Concatenates result sets and runs an implicit distinct sort (Deduplicated).

-- Example 5.1: Top 5 Highest Revenue Products UNION ALL Top 5 Highest Profit Products
(
    SELECT 'Top Revenue' AS metric_type, product_name, revenue AS metric_value
    FROM sales_data
    ORDER BY revenue DESC
    LIMIT 5
)
UNION ALL
(
    SELECT 'Top Profit' AS metric_type, product_name, profit AS metric_value
    FROM sales_data
    ORDER BY profit DESC
    LIMIT 5
);

-- Example 5.2: Distinct product list across high-volume and high-margin segments using UNION
(
    SELECT product_name FROM sales_data WHERE quantity >= 8
)
UNION
(
    SELECT product_name FROM sales_data WHERE profit > 10000
)
LIMIT 20;

-- =====================================================================================
-- 6. DATE AND TIME FUNCTIONS DEMONSTRATION
-- =====================================================================================
-- Note: As noted in project requirements, the raw CSV dataset is static and contains no
-- transaction timestamps. However, the system created_at timestamp and simulated temporal
-- scenarios demonstrate full MySQL 8.0 Date & Time mastery.

SELECT 
    CURRENT_DATE() AS system_current_date,
    NOW() AS system_current_timestamp,
    created_at AS record_created_timestamp,
    YEAR(created_at) AS record_year,
    MONTHNAME(created_at) AS record_month_name,
    DAYOFWEEK(created_at) AS record_day_of_week,
    -- Date Arithmetic: Simulate a 30-day return policy expiration
    DATE_ADD(created_at, INTERVAL 30 DAY) AS return_window_expiry_date,
    -- Date Difference calculation
    DATEDIFF(DATE_ADD(created_at, INTERVAL 30 DAY), created_at) AS days_allowed_for_return
FROM sales_data
LIMIT 5;
