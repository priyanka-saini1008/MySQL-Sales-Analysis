-- =====================================================================================
-- SCRIPT 10: STORED PROCEDURES AND USER-DEFINED FUNCTIONS
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Mastery of procedural SQL in MySQL 8.0 CE:
--     - Stored Procedures with IN, OUT, and INOUT parameters
--     - Deterministic User-Defined Stored Functions (UDF)
--     - Proper delimiter management (`DELIMITER //`) for Workbench compatibility
--     - Parameterized reporting, operational routines, and execution demonstrations
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. STORED FUNCTIONS (SCALAR DETERMINISTIC FUNCTIONS)
-- =====================================================================================

-- Function 1: Calculate Profit Margin Percentage
-- Formula: (Profit / Revenue) * 100 with zero-division safety
DROP FUNCTION IF EXISTS fn_calculate_profit_margin;

DELIMITER //

CREATE FUNCTION fn_calculate_profit_margin (
    p_profit DECIMAL(12,2),
    p_revenue DECIMAL(12,2)
)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_margin DECIMAL(5,2);
    
    IF p_revenue IS NULL OR p_revenue = 0 THEN
        SET v_margin = 0.00;
    ELSE
        SET v_margin = ROUND((p_profit / p_revenue) * 100, 2);
    END IF;
    
    RETURN v_margin;
END //

DELIMITER ;

-- Function 2: Classify Order Tier by Revenue
DROP FUNCTION IF EXISTS fn_classify_order_tier;

DELIMITER //

CREATE FUNCTION fn_classify_order_tier (
    p_revenue DECIMAL(12,2)
)
RETURNS VARCHAR(30)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_tier VARCHAR(30);
    
    IF p_revenue >= 30000.00 THEN
        SET v_tier = 'Tier 1: High Value';
    ELSEIF p_revenue >= 15000.00 THEN
        SET v_tier = 'Tier 2: Medium Value';
    ELSEIF p_revenue >= 5000.00 THEN
        SET v_tier = 'Tier 3: Standard Value';
    ELSE
        SET v_tier = 'Tier 4: Entry Value';
    END IF;
    
    RETURN v_tier;
END //

DELIMITER ;

-- Test Stored Functions
SELECT 
    product_name,
    revenue,
    profit,
    fn_calculate_profit_margin(profit, revenue) AS calculated_margin_pct,
    fn_classify_order_tier(revenue) AS order_tier_classification
FROM sales_data
LIMIT 10;

-- =====================================================================================
-- 2. STORED PROCEDURES (PARAMETERIZED REPORTING & ANALYTICS)
-- =====================================================================================

-- Procedure 1: Get Category Performance Summary (With IN and OUT Parameters)
DROP PROCEDURE IF EXISTS sp_get_category_summary;

DELIMITER //

CREATE PROCEDURE sp_get_category_summary (
    IN p_category_pattern VARCHAR(255),
    OUT p_total_orders INT,
    OUT p_total_revenue DECIMAL(12,2),
    OUT p_total_profit DECIMAL(12,2),
    OUT p_avg_margin DECIMAL(5,2)
)
BEGIN
    SELECT 
        COUNT(*),
        ROUND(SUM(revenue), 2),
        ROUND(SUM(profit), 2),
        ROUND((SUM(profit) / SUM(revenue)) * 100, 2)
    INTO 
        p_total_orders,
        p_total_revenue,
        p_total_profit,
        p_avg_margin
    FROM sales_data
    WHERE category LIKE CONCAT('%', p_category_pattern, '%');
END //

DELIMITER ;

-- Execute Procedure 1 and display output variables
CALL sp_get_category_summary('HardDriveAccessories', @orders, @revenue, @profit, @margin);
SELECT 
    @orders AS category_orders,
    @revenue AS category_revenue,
    @profit AS category_profit,
    @margin AS category_avg_margin_pct;

-- Procedure 2: Top N Products by Geographic Region (Dynamic Ranking Procedure)
DROP PROCEDURE IF EXISTS sp_top_n_products_by_region;

DELIMITER //

CREATE PROCEDURE sp_top_n_products_by_region (
    IN p_region VARCHAR(50),
    IN p_limit_count INT
)
BEGIN
    SELECT 
        product_name,
        category,
        region,
        ROUND(SUM(revenue), 2) AS regional_revenue,
        ROUND(SUM(profit), 2) AS regional_profit,
        ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS margin_pct
    FROM sales_data
    WHERE region = p_region
    GROUP BY product_name, category, region
    ORDER BY regional_revenue DESC
    LIMIT p_limit_count;
END //

DELIMITER ;

-- Execute Procedure 2 for the 'North' region for top 5 products
CALL sp_top_n_products_by_region('North', 5);

-- Procedure 3: Channel and Segment Matrix Report (Multi-resultset operational procedure)
DROP PROCEDURE IF EXISTS sp_channel_segment_analysis;

DELIMITER //

CREATE PROCEDURE sp_channel_segment_analysis (
    IN p_channel_name VARCHAR(50)
)
BEGIN
    -- Resultset 1: Customer segment performance within the specified channel
    SELECT 
        customer_segment,
        COUNT(*) AS transaction_volume,
        ROUND(SUM(revenue), 2) AS total_revenue,
        ROUND(SUM(profit), 2) AS total_profit
    FROM sales_data
    WHERE sales_channel = p_channel_name
    GROUP BY customer_segment
    ORDER BY total_revenue DESC;
    
    -- Resultset 2: Top 3 product categories sold through this channel
    SELECT 
        category,
        ROUND(SUM(revenue), 2) AS category_revenue
    FROM sales_data
    WHERE sales_channel = p_channel_name
    GROUP BY category
    ORDER BY category_revenue DESC
    LIMIT 3;
END //

DELIMITER ;

-- Execute Procedure 3 for 'Marketplace'
CALL sp_channel_segment_analysis('Marketplace');
