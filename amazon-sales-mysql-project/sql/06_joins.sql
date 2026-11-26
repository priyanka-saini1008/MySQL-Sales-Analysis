-- =====================================================================================
-- SCRIPT 06: RELATIONAL JOINS & DIMENSIONAL MODELING
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Comprehensive demonstration of all relational join types in MySQL 8.0:
--   INNER JOIN, LEFT JOIN, RIGHT JOIN, CROSS JOIN, and SELF JOIN.
--   Utilizes Star Schema normalized tables (dim_product, dim_category, dim_region,
--   dim_channel, dim_segment, fact_sales) populated purely from real dataset values.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. INNER JOIN: MULTI-TABLE FACT TO DIMENSION JOIN
-- =====================================================================================
-- Explanation: INNER JOIN returns only records where matching foreign keys exist in all joined tables.

-- Query 1.1: Complete Star Schema Join: Fact Sales joined with all 5 Dimensions
SELECT 
    f.fact_sale_id,
    p.product_name,
    c.category_name,
    c.main_department,
    r.region_name,
    ch.channel_name,
    seg.segment_name,
    f.quantity,
    f.revenue,
    f.profit
FROM fact_sales f
INNER JOIN dim_product p ON f.product_id = p.product_id
INNER JOIN dim_category c ON f.category_id = c.category_id
INNER JOIN dim_region r ON f.region_id = r.region_id
INNER JOIN dim_channel ch ON f.channel_id = ch.channel_id
INNER JOIN dim_segment seg ON f.segment_id = seg.segment_id
LIMIT 15;

-- Query 1.2: Revenue by Category via INNER JOIN
SELECT 
    c.category_name,
    c.main_department,
    COUNT(f.fact_sale_id) AS total_orders,
    ROUND(SUM(f.revenue), 2) AS total_revenue,
    ROUND(SUM(f.profit), 2) AS total_profit
FROM fact_sales f
INNER JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.category_name, c.main_department
ORDER BY total_revenue DESC
LIMIT 15;

-- Query 1.3: Profit by Region via INNER JOIN
SELECT 
    r.region_name,
    COUNT(f.fact_sale_id) AS transactions,
    ROUND(SUM(f.revenue), 2) AS total_revenue,
    ROUND(SUM(f.profit), 2) AS total_profit,
    ROUND((SUM(f.profit) / SUM(f.revenue)) * 100, 2) AS profit_margin_pct
FROM fact_sales f
INNER JOIN dim_region r ON f.region_id = r.region_id
GROUP BY r.region_name
ORDER BY total_profit DESC;

-- Query 1.4: Revenue by Sales Channel via INNER JOIN
SELECT 
    ch.channel_name,
    ch.channel_type,
    COUNT(f.fact_sale_id) AS orders_handled,
    ROUND(SUM(f.revenue), 2) AS channel_revenue,
    ROUND(SUM(f.profit), 2) AS channel_profit
FROM fact_sales f
INNER JOIN dim_channel ch ON f.channel_id = ch.channel_id
GROUP BY ch.channel_name, ch.channel_type
ORDER BY channel_revenue DESC;

-- Query 1.5: Customer Segment Performance via INNER JOIN
SELECT 
    seg.segment_name,
    COUNT(f.fact_sale_id) AS customer_orders,
    SUM(f.quantity) AS total_units_bought,
    ROUND(SUM(f.revenue), 2) AS segment_revenue,
    ROUND(SUM(f.profit), 2) AS segment_profit,
    ROUND(AVG(f.revenue), 2) AS avg_order_value
FROM fact_sales f
INNER JOIN dim_segment seg ON f.segment_id = seg.segment_id
GROUP BY seg.segment_name
ORDER BY segment_revenue DESC;

-- =====================================================================================
-- 2. LEFT JOIN: PRESERVING ALL LEFT ROWS (INCLUDING UNMATCHED)
-- =====================================================================================
-- Explanation: Returns all rows from the left table, plus matched rows from the right table.
-- If no match exists, right side columns are populated with NULL.

-- Query 2.1: Category Dimension Performance (Preserving all categories even with 0 sales)
SELECT 
    c.category_id,
    c.category_name,
    COUNT(f.fact_sale_id) AS sales_volume,
    COALESCE(ROUND(SUM(f.revenue), 2), 0.00) AS total_revenue
FROM dim_category c
LEFT JOIN fact_sales f ON c.category_id = f.category_id
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC
LIMIT 15;

-- Query 2.2: Identifying Products or Dimensions with Missing Matches (Anti-Join Pattern)
-- Let us temporarily insert an unassociated dummy product into `dim_product` to demonstrate unmatched detection
INSERT IGNORE INTO dim_product (product_name, category_id, actual_price, discount, rating, rating_count)
VALUES ('Demo Unsold Prototype Smart Device 2026', 1, 9999.00, 10.00, 4.5, 10);

-- Detect products in catalog that have NEVER recorded a sale in `fact_sales`
SELECT 
    p.product_id,
    p.product_name,
    p.actual_price,
    f.fact_sale_id
FROM dim_product p
LEFT JOIN fact_sales f ON p.product_id = f.product_id
WHERE f.fact_sale_id IS NULL;

-- Clean up demonstration record
DELETE FROM dim_product WHERE product_name = 'Demo Unsold Prototype Smart Device 2026';

-- =====================================================================================
-- 3. RIGHT JOIN: PRESERVING ALL RIGHT ROWS
-- =====================================================================================
-- Explanation: Returns all rows from the right table, and matched rows from the left table.

-- Query 3.1: Regional analysis using RIGHT JOIN from fact to dim_region
SELECT 
    r.region_name,
    COUNT(f.fact_sale_id) AS total_orders,
    COALESCE(ROUND(SUM(f.revenue), 2), 0.00) AS total_revenue
FROM fact_sales f
RIGHT JOIN dim_region r ON f.region_id = r.region_id
GROUP BY r.region_name;

-- =====================================================================================
-- 4. CROSS JOIN: CARTESIAN PRODUCT
-- =====================================================================================
-- Explanation: Produces every possible combination between rows of two tables (M x N rows).
-- Used in business modeling to generate complete matrices (e.g. all Regions x all Channels).

-- Query 4.1: Complete Region x Sales Channel Opportunity Matrix
-- Compares actual revenue achieved vs theoretical coverage
SELECT 
    r.region_name,
    ch.channel_name,
    COUNT(f.fact_sale_id) AS actual_orders,
    COALESCE(ROUND(SUM(f.revenue), 2), 0.00) AS total_revenue
FROM dim_region r
CROSS JOIN dim_channel ch
LEFT JOIN fact_sales f ON r.region_id = f.region_id AND ch.channel_id = f.channel_id
GROUP BY r.region_name, ch.channel_name
ORDER BY r.region_name, ch.channel_name;

-- =====================================================================================
-- 5. SELF JOIN: JOINING A TABLE TO ITSELF
-- =====================================================================================
-- Explanation: Evaluates relationships between rows within the same table.

-- Query 5.1: Compare products within the same category having identical ratings but different prices
-- Evaluates price dispersion for equally rated alternatives
SELECT 
    p1.product_id AS product_id_1,
    LEFT(p1.product_name, 40) AS product_1,
    p2.product_id AS product_id_2,
    LEFT(p2.product_name, 40) AS product_2,
    p1.category_id,
    p1.rating,
    p1.actual_price AS price_prod_1,
    p2.actual_price AS price_prod_2,
    ABS(p1.actual_price - p2.actual_price) AS price_difference
FROM dim_product p1
JOIN dim_product p2 
  ON p1.category_id = p2.category_id 
 AND p1.rating = p2.rating
 AND p1.product_id < p2.product_id
WHERE p1.rating >= 4.5
ORDER BY price_difference DESC
LIMIT 15;
