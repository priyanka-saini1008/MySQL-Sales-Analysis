-- =====================================================================================
-- SCRIPT 09: DATABASE VIEWS AND QUERY PERFORMANCE INDEXING
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   1. Create reusable enterprise SQL Views for reporting, BI abstraction, and security.
--   2. Build Single-Column and Composite B-Tree Indexes to accelerate analytics.
--   3. Demonstrate query optimization using MySQL EXPLAIN (Execution Plan analysis).
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. ENTERPRISE BUSINESS VIEWS
-- =====================================================================================

-- View 1: Executive KPI Summary View
-- Abstract high-level financial metrics for C-level dashboards
CREATE OR REPLACE VIEW v_executive_financial_kpis AS
SELECT 
    COUNT(*) AS total_orders,
    COUNT(DISTINCT product_name) AS unique_products_sold,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS overall_profit_margin_pct,
    ROUND(AVG(revenue), 2) AS avg_order_value,
    ROUND(AVG(rating), 2) AS weighted_avg_rating
FROM sales_data;

-- View 2: Category Performance View
-- Provides pre-aggregated category health metrics with margin classifications
CREATE OR REPLACE VIEW v_category_performance_summary AS
SELECT 
    category,
    COUNT(*) AS total_transactions,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(revenue), 2) AS category_revenue,
    ROUND(SUM(profit), 2) AS category_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct,
    ROUND(AVG(discount), 2) AS avg_discount_pct,
    ROUND(AVG(rating), 2) AS avg_category_rating
FROM sales_data
GROUP BY category;

-- View 3: Regional Channel Matrix View
-- Cross-tabulation of regional performance across distribution channels
CREATE OR REPLACE VIEW v_regional_channel_matrix AS
SELECT 
    region,
    sales_channel,
    COUNT(*) AS transaction_count,
    SUM(quantity) AS units_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY region, sales_channel;

-- View 4: Product Master Catalog Insights
-- Deduplicated catalog with lifetime performance, ratings, and pricing
CREATE OR REPLACE VIEW v_product_catalog_insights AS
SELECT 
    product_name,
    category,
    MAX(actual_price) AS catalog_price,
    ROUND(AVG(discount), 2) AS avg_offered_discount,
    ROUND(AVG(rating), 2) AS product_rating,
    MAX(rating_count) AS review_volume,
    COUNT(*) AS lifetime_orders,
    SUM(quantity) AS lifetime_units_sold,
    ROUND(SUM(revenue), 2) AS lifetime_revenue,
    ROUND(SUM(profit), 2) AS lifetime_profit
FROM sales_data
GROUP BY product_name, category;

-- View 5: High-Risk / Low-Margin Alert View
-- Monitors products with thin margins (< 10%) or heavy discounts (> 60%)
CREATE OR REPLACE VIEW v_low_margin_heavy_discount_alerts AS
SELECT 
    sale_id,
    product_name,
    category,
    discount,
    revenue,
    profit,
    ROUND((profit / revenue) * 100, 2) AS profit_margin_pct
FROM sales_data
WHERE (profit / revenue) * 100 < 10.00 
   OR discount >= 60.00;

-- Query the created views
SELECT * FROM v_executive_financial_kpis;
SELECT * FROM v_category_performance_summary ORDER BY category_revenue DESC LIMIT 5;
SELECT * FROM v_regional_channel_matrix ORDER BY region, total_revenue DESC LIMIT 6;
SELECT * FROM v_product_catalog_insights ORDER BY lifetime_revenue DESC LIMIT 5;
SELECT * FROM v_low_margin_heavy_discount_alerts LIMIT 5;

-- =====================================================================================
-- 2. PERFORMANCE INDEXING STRATEGY (B-TREE INDEXES)
-- =====================================================================================

-- Show existing indexes on table before index creation
SHOW INDEX FROM sales_data;

-- Index 1: Single-column index on Category
-- Accelerates category-based filtering and GROUP BY queries
CREATE INDEX idx_sales_category ON sales_data (category);

-- Index 2: Single-column index on Region
-- Accelerates regional slice-and-dice operations
CREATE INDEX idx_sales_region ON sales_data (region);

-- Index 3: Single-column index on Sales Channel
CREATE INDEX idx_sales_channel ON sales_data (sales_channel);

-- Index 4: Single-column index on Customer Segment
CREATE INDEX idx_sales_segment ON sales_data (customer_segment);

-- Index 5: Composite Index on (category, revenue)
-- Optimizes queries filtering by category and sorting/aggregating revenue
CREATE INDEX idx_sales_cat_revenue ON sales_data (category, revenue DESC);

-- Index 6: Composite Index on (region, profit)
-- Optimizes queries filtering by region and analyzing profit
CREATE INDEX idx_sales_region_profit ON sales_data (region, profit DESC);

-- Index 7: Prefix Index on long product_name (avoids excessive index size)
CREATE INDEX idx_sales_product_prefix ON sales_data (product_name(100));

-- Show updated indexes
SHOW INDEX FROM sales_data;

-- =====================================================================================
-- 3. EXPLAIN & QUERY EXECUTION PLAN OPTIMIZATION
-- =====================================================================================

-- Test 1: EXPLAIN analysis on Category-filtered aggregation
-- Expectation: Uses `idx_sales_cat_revenue` or `idx_sales_category`, avoiding full table scan
EXPLAIN 
SELECT product_name, revenue, profit
FROM sales_data
WHERE category = 'Computers&Accessories|Accessories&Peripherals|HardDriveAccessories|Caddies'
ORDER BY revenue DESC;

-- Test 2: EXPLAIN analysis on Region & Profit analysis
-- Expectation: Uses `idx_sales_region_profit` index
EXPLAIN 
SELECT product_name, region, profit
FROM sales_data
WHERE region = 'West' AND profit > 5000;

-- Test 3: EXPLAIN with EXPLAIN FORMAT=TREE (MySQL 8.0 Graphical / Hierarchical Plan)
EXPLAIN FORMAT=TREE
SELECT 
    c.category_name,
    ROUND(SUM(f.revenue), 2) AS total_revenue
FROM fact_sales f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.category_name
ORDER BY total_revenue DESC
LIMIT 5;
