-- =====================================================================================
-- SCRIPT 12: DATA QUALITY & VALIDATION AUDIT SUITE
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Comprehensive production data quality assurance, null checks, outlier detection,
--   integrity verification, constraint validation, and duplicate audits.
--   Preserves and substantially expands the original project's data validation queries.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. ORIGINAL VALIDATION QUERIES (PRESERVED & ENHANCED)
-- =====================================================================================

-- Validation 1.1: Find Missing Revenue Values (Original Query)
-- Expected Outcome: 0 rows (All 100,000 transactions have valid non-null revenues).
SELECT *
FROM sales_data
WHERE revenue IS NULL;

-- Validation 1.2: Find Negative Profit Values (Original Query)
-- Expected Outcome: 0 rows (Dataset contains purely positive profit transactions; lowest profit is 5.30).
SELECT *
FROM sales_data
WHERE profit < 0;

-- Validation 1.3: Find Duplicate Products (Original Query)
-- Business Context: In this dataset, 1,351 unique products are sold repeatedly across 100,000 order transactions.
-- These duplicates represent legitimate recurring sales, NOT accidental data redundancy.
SELECT 
    product_name,
    COUNT(*) AS order_transaction_occurrences,
    SUM(quantity) AS total_units_sold,
    ROUND(SUM(revenue), 2) AS cumulative_revenue
FROM sales_data
GROUP BY product_name
HAVING COUNT(*) > 1
ORDER BY order_transaction_occurrences DESC
LIMIT 15;

-- =====================================================================================
-- 2. ENTERPRISE NULL AUDIT ACROSS ALL ATTRIBUTES
-- =====================================================================================

-- Validation 2.1: Matrix of Missing Values across every column
SELECT 
    COUNT(*) AS total_records,
    SUM(CASE WHEN product_name IS NULL OR TRIM(product_name) = '' THEN 1 ELSE 0 END) AS missing_product_names,
    SUM(CASE WHEN category IS NULL OR TRIM(category) = '' THEN 1 ELSE 0 END) AS missing_categories,
    SUM(CASE WHEN actual_price IS NULL THEN 1 ELSE 0 END) AS missing_actual_prices,
    SUM(CASE WHEN discount IS NULL THEN 1 ELSE 0 END) AS missing_discounts,
    SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_ratings,
    SUM(CASE WHEN rating_count IS NULL THEN 1 ELSE 0 END) AS null_rating_counts,
    SUM(CASE WHEN region IS NULL THEN 1 ELSE 0 END) AS missing_regions,
    SUM(CASE WHEN sales_channel IS NULL THEN 1 ELSE 0 END) AS missing_channels,
    SUM(CASE WHEN customer_segment IS NULL THEN 1 ELSE 0 END) AS missing_segments,
    SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END) AS missing_quantities,
    SUM(CASE WHEN revenue IS NULL THEN 1 ELSE 0 END) AS missing_revenues,
    SUM(CASE WHEN profit IS NULL THEN 1 ELSE 0 END) AS missing_profits
FROM sales_data;

-- =====================================================================================
-- 3. DOMAIN INTEGRITY & BOUNDARY SANITY CHECKS
-- =====================================================================================

-- Validation 3.1: Check for invalid Rating values (Valid: 0.0 to 5.0)
SELECT sale_id, product_name, rating
FROM sales_data
WHERE rating < 0.0 OR rating > 5.0;

-- Validation 3.2: Check for invalid Discount percentages (Valid: 0.00% to 100.00%)
SELECT sale_id, product_name, discount
FROM sales_data
WHERE discount < 0.00 OR discount > 100.00;

-- Validation 3.3: Check for invalid Quantities (Valid: > 0)
SELECT sale_id, product_name, quantity
FROM sales_data
WHERE quantity <= 0;

-- Validation 3.4: Check for negative or zero Prices
SELECT sale_id, product_name, actual_price
FROM sales_data
WHERE actual_price <= 0.00;

-- Validation 3.5: Verify allowable discrete values in categorical columns
SELECT 'Invalid Regions' AS test_name, COUNT(*) AS anomaly_count
FROM sales_data
WHERE region NOT IN ('East', 'North', 'South', 'West')
UNION ALL
SELECT 'Invalid Channels', COUNT(*)
FROM sales_data
WHERE sales_channel NOT IN ('Offline', 'Marketplace', 'Online')
UNION ALL
SELECT 'Invalid Segments', COUNT(*)
FROM sales_data
WHERE customer_segment NOT IN ('Consumer', 'Corporate', 'Small Business');

-- =====================================================================================
-- 4. FINANCIAL & LOGICAL CONSISTENCY CHECKS
-- =====================================================================================

-- Validation 4.1: Check if Profit exceeds Total Revenue (Impossible financial anomaly)
SELECT sale_id, product_name, revenue, profit
FROM sales_data
WHERE profit > revenue;

-- Validation 4.2: Profit Margin Outlier Inspection
-- Flag transactions with profit margin > 90% or < 1% for managerial audit
SELECT 
    sale_id,
    product_name,
    category,
    revenue,
    profit,
    ROUND((profit / revenue) * 100, 2) AS profit_margin_pct
FROM sales_data
WHERE (profit / revenue) * 100 > 90.00 
   OR (profit / revenue) * 100 < 1.00
ORDER BY profit_margin_pct DESC
LIMIT 15;

-- =====================================================================================
-- 5. REFERENTIAL INTEGRITY AUDIT (ORPHAN DETECTION)
-- =====================================================================================

-- Validation 5.1: Check for orphaned records in fact_sales referencing non-existent dimension keys
SELECT 
    (SELECT COUNT(*) FROM fact_sales f LEFT JOIN dim_product p ON f.product_id = p.product_id WHERE p.product_id IS NULL) AS orphan_product_fk,
    (SELECT COUNT(*) FROM fact_sales f LEFT JOIN dim_category c ON f.category_id = c.category_id WHERE c.category_id IS NULL) AS orphan_category_fk,
    (SELECT COUNT(*) FROM fact_sales f LEFT JOIN dim_region r ON f.region_id = r.region_id WHERE r.region_id IS NULL) AS orphan_region_fk,
    (SELECT COUNT(*) FROM fact_sales f LEFT JOIN dim_channel ch ON f.channel_id = ch.channel_id WHERE ch.channel_id IS NULL) AS orphan_channel_fk,
    (SELECT COUNT(*) FROM fact_sales f LEFT JOIN dim_segment s ON f.segment_id = s.segment_id WHERE s.segment_id IS NULL) AS orphan_segment_fk;
