-- =====================================================================================
-- SCRIPT 07: WINDOW FUNCTIONS (ANALYTIC SQL)
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Mastery of MySQL 8.0 Window (Analytic) Functions:
--   ROW_NUMBER(), RANK(), DENSE_RANK(), LEAD(), LAG(), FIRST_VALUE(), LAST_VALUE(), NTILE().
--   In-depth explanation and practical implementation of:
--     - OVER()
--     - PARTITION BY
--     - ORDER BY inside OVER()
--     - Frame Specifications: ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
--     - Frame Specifications: ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
--   Every query is tied strictly to the Amazon dataset's product, category, and regional dimensions.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- WINDOW FUNCTION SYNTAX & MECHANICS CHEATSHEET
-- =====================================================================================
/*
 General Window Function Syntax:
   FUNCTION() OVER (
       [PARTITION BY partition_column]
       [ORDER BY sort_column [ASC|DESC]]
       [ROWS BETWEEN frame_start AND frame_end]
   )

 Key Concepts:
 1. OVER(): Defines the window (set of rows) the function operates on. Unlike GROUP BY,
    window functions do not collapse rows; each row retains its unique identity.
 2. PARTITION BY: Divides rows into distinct groups (e.g. per category or per region).
 3. ORDER BY: Establishes the sequence of rows within each partition.
 4. Default Window Frame: If ORDER BY is specified without a frame clause, the default is:
    RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW.
 5. Window Frame for LAST_VALUE: To look all the way to the end of a partition, you MUST specify:
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING.
*/

-- =====================================================================================
-- 1. ROW_NUMBER(), RANK(), AND DENSE_RANK()
-- =====================================================================================

-- Business Example 1: Rank Top 10 Products by Total Revenue across the Entire Enterprise
WITH product_revenue_summary AS (
    SELECT 
        product_name,
        category,
        ROUND(SUM(revenue), 2) AS total_revenue
    FROM sales_data
    GROUP BY product_name, category
)
SELECT 
    ROW_NUMBER() OVER (ORDER BY total_revenue DESC) AS enterprise_row_num,
    RANK() OVER (ORDER BY total_revenue DESC) AS enterprise_rank,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS enterprise_dense_rank,
    product_name,
    category,
    total_revenue
FROM product_revenue_summary
LIMIT 10;

-- Business Example 2: Rank Products Separately WITHIN Each Category (PARTITION BY)
-- Identifies top 3 products in each category using a CTE filter
WITH ranked_category_products AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY category 
            ORDER BY SUM(revenue) DESC
        ) AS rank_in_category
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    rank_in_category,
    product_name,
    product_revenue
FROM ranked_category_products
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;

-- Business Example 3: Rank Regions by Total Profit
WITH region_profit_summary AS (
    SELECT 
        region,
        ROUND(SUM(revenue), 2) AS total_revenue,
        ROUND(SUM(profit), 2) AS total_profit,
        ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS margin_pct
    FROM sales_data
    GROUP BY region
)
SELECT 
    DENSE_RANK() OVER (ORDER BY total_profit DESC) AS profit_rank,
    region,
    total_revenue,
    total_profit,
    margin_pct
FROM region_profit_summary;

-- Business Example 4: Use ROW_NUMBER() to identify the #1 Top Revenue Product in each Category
WITH category_champions AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS total_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY category 
            ORDER BY SUM(revenue) DESC
        ) AS product_rank
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    product_name AS champion_product,
    total_revenue AS champion_revenue
FROM category_champions
WHERE product_rank = 1
ORDER BY total_revenue DESC
LIMIT 15;

-- Business Example 5 & 6: Comparing RANK() vs DENSE_RANK() with Tied Values
-- Explanation:
--   - RANK() leaves gaps after ties (e.g., 1, 2, 2, 4).
--   - DENSE_RANK() does not leave gaps (e.g., 1, 2, 2, 3).
WITH rounded_ratings AS (
    SELECT DISTINCT
        product_name,
        actual_price,
        rating
    FROM sales_data
    WHERE rating IS NOT NULL
)
SELECT 
    product_name,
    actual_price,
    rating,
    RANK() OVER (ORDER BY rating DESC) AS rating_rank_with_gaps,
    DENSE_RANK() OVER (ORDER BY rating DESC) AS rating_dense_rank_no_gaps
FROM rounded_ratings
ORDER BY rating DESC, actual_price DESC
LIMIT 15;

-- =====================================================================================
-- 2. LAG() AND LEAD(): INTER-ROW RELATIVE COMPARISONS
-- =====================================================================================

-- Business Example 7: Use LAG() to compare each product's revenue with the previous ranked product
-- Calculates exact revenue drop-off between consecutive ranks
WITH ranked_catalog AS (
    SELECT 
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY product_name
)
SELECT 
    DENSE_RANK() OVER (ORDER BY product_revenue DESC) AS sales_rank,
    product_name,
    product_revenue,
    LAG(product_revenue, 1) OVER (ORDER BY product_revenue DESC) AS prev_higher_revenue,
    ROUND(product_revenue - LAG(product_revenue, 1) OVER (ORDER BY product_revenue DESC), 2) AS revenue_difference_vs_prev
FROM ranked_catalog
ORDER BY product_revenue DESC
LIMIT 15;

-- Business Example 8: Use LEAD() to compare each product's revenue with the next ranked product
WITH category_lead_analysis AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    product_name,
    product_revenue,
    LEAD(product_revenue, 1) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
    ) AS next_lower_product_revenue,
    ROUND(product_revenue - LEAD(product_revenue, 1) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
    ), 2) AS revenue_lead_margin
FROM category_lead_analysis
ORDER BY category, product_revenue DESC
LIMIT 20;

-- =====================================================================================
-- 3. FIRST_VALUE() AND LAST_VALUE() WITH WINDOW FRAMES
-- =====================================================================================

-- Business Example 9: Use FIRST_VALUE() to find highest-revenue product per category
-- Shows every product alongside its category's undisputed top seller
WITH product_cat_rev AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    product_name,
    product_revenue,
    FIRST_VALUE(product_name) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
    ) AS highest_revenue_product_in_category,
    FIRST_VALUE(product_revenue) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
    ) AS category_top_revenue
FROM product_cat_rev
ORDER BY category, product_revenue DESC
LIMIT 20;

-- Business Example 10: Use LAST_VALUE() with explicit framing to find lowest-revenue product per category
-- CRITICAL WINDOW FRAME LESSON:
-- Default frame stops at CURRENT ROW, which causes LAST_VALUE() to return the current row instead of the true last!
-- We MUST specify: ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING.
WITH product_cat_rev AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    product_name,
    product_revenue,
    FIRST_VALUE(product_name) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS category_best_seller,
    LAST_VALUE(product_name) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS category_lowest_seller,
    LAST_VALUE(product_revenue) OVER (
        PARTITION BY category 
        ORDER BY product_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS category_lowest_revenue
FROM product_cat_rev
ORDER BY category, product_revenue DESC
LIMIT 20;

-- =====================================================================================
-- 4. NTILE(): QUARTILE AND PERCENTILE SEGMENTATION
-- =====================================================================================

-- Business Example 11: Use NTILE(4) to divide products into four revenue quartiles
-- Quartile 1 = Top 25% Revenue Generators (Enterprise Platinum tier)
-- Quartile 2 = Upper Middle Tier (Gold tier)
-- Quartile 3 = Lower Middle Tier (Silver tier)
-- Quartile 4 = Bottom 25% (Bronze tier)
WITH product_totals AS (
    SELECT 
        product_name,
        category,
        ROUND(SUM(revenue), 2) AS total_revenue
    FROM sales_data
    GROUP BY product_name, category
)
SELECT 
    product_name,
    category,
    total_revenue,
    NTILE(4) OVER (ORDER BY total_revenue DESC) AS revenue_quartile,
    CASE NTILE(4) OVER (ORDER BY total_revenue DESC)
        WHEN 1 THEN 'Tier 1: Top 25% (Platinum)'
        WHEN 2 THEN 'Tier 2: 50%-75% (Gold)'
        WHEN 3 THEN 'Tier 3: 25%-50% (Silver)'
        WHEN 4 THEN 'Tier 4: Bottom 25% (Bronze)'
    END AS tier_label
FROM product_totals
ORDER BY total_revenue DESC
LIMIT 20;

-- Summary of Quartile Contribution:
WITH product_quartiles AS (
    SELECT 
        product_name,
        SUM(revenue) AS total_revenue,
        NTILE(4) OVER (ORDER BY SUM(revenue) DESC) AS revenue_quartile
    FROM sales_data
    GROUP BY product_name
)
SELECT 
    revenue_quartile,
    COUNT(*) AS product_count,
    ROUND(SUM(total_revenue), 2) AS quartile_total_revenue,
    ROUND(AVG(total_revenue), 2) AS avg_product_revenue
FROM product_quartiles
GROUP BY revenue_quartile
ORDER BY revenue_quartile ASC;

-- =====================================================================================
-- 5. RUNNING TOTALS & MOVING AGGREGATES (WINDOW FRAMING)
-- =====================================================================================

-- Example 12: Running Total of Revenue by Product Order
-- Demonstrates: ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
WITH ranked_top_products AS (
    SELECT 
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY product_name
    ORDER BY product_revenue DESC
    LIMIT 10
)
SELECT 
    ROW_NUMBER() OVER (ORDER BY product_revenue DESC) AS ranking,
    product_name,
    product_revenue,
    SUM(product_revenue) OVER (
        ORDER BY product_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_running_revenue
FROM ranked_top_products;
