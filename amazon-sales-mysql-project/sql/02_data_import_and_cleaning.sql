-- =====================================================================================
-- SCRIPT 02: DATA IMPORT AND CLEANING PIPELINE
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   1. Provide production-grade CSV import mechanisms (LOAD DATA INFILE & Workbench Wizard).
--   2. Clean raw textual data:
--        - Strip Indian Rupee symbol '₹' and commas from Actual_Price
--        - Strip percentage sign '%' from Discount
--        - Convert corrupted rating value '|' to NULL
--        - Strip commas from Rating_Count and convert empty strings to NULL
--        - Preserve valid duplicate product sales rows (representing legitimate orders)
--   3. Populate the cleaned production table (`sales_data`).
--   4. Populate the normalized Star Schema dimensions and fact table.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. IMPORT METHODS EXPLAINED FOR MYSQL WORKBENCH 8.0 CE
-- =====================================================================================
/*
 METHOD A: MySQL Workbench Table Data Import Wizard (Beginner Friendly GUI)
 -------------------------------------------------------------------------
 1. In MySQL Workbench, expand `amazon_sales_project` in the Schemas Navigator.
 2. Right-click table `staging_amazon_sales` -> Click 'Table Data Import Wizard'.
 3. Browse to `dataset/amazon_big_analyst_dataset.csv`.
 4. Choose 'Use existing table' -> `staging_amazon_sales`.
 5. Match the CSV columns to table columns and click Next to complete import.

 METHOD B: High-Performance SQL Script (LOAD DATA LOCAL INFILE)
 --------------------------------------------------------------
 To use LOAD DATA LOCAL INFILE in MySQL 8.0:
 Run: SET GLOBAL local_infile = 1; in Workbench, and enable 'local-infile=1' in connection settings.
*/

-- Enable local infile on server if permissions permit
SET GLOBAL local_infile = 1;

-- High-performance bulk load into staging table
-- Update the file path below to match your local absolute path if executing directly
/*
LOAD DATA LOCAL INFILE 'C:/Users/ThunderGod/Desktop/1 SQL/amazon-sales-mysql-project/dataset/amazon_big_analyst_dataset.csv'
INTO TABLE staging_amazon_sales
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' 
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(Product_Name, Category, Actual_Price, Discount, Rating, Rating_Count, Region, Sales_Channel, Customer_Segment, Quantity, Revenue, Profit);
*/

-- =====================================================================================
-- 2. DIRECT PIPELINE LOAD & SANITIZATION FROM STAGING INTO PRODUCTION (`sales_data`)
-- =====================================================================================
-- If data was loaded into `staging_amazon_sales`, this ETL query cleans and populates `sales_data`.

-- Clear existing data in sales_data before reloading
TRUNCATE TABLE sales_data;

INSERT INTO sales_data (
    product_name,
    category,
    actual_price,
    discount,
    rating,
    rating_count,
    region,
    sales_channel,
    customer_segment,
    quantity,
    revenue,
    profit
)
SELECT 
    TRIM(Product_Name) AS product_name,
    TRIM(Category) AS category,
    
    -- Clean Actual_Price: Remove '₹', remove commas, convert to DECIMAL(10,2)
    CAST(REPLACE(REPLACE(Actual_Price, '₹', ''), ',', '') AS DECIMAL(10,2)) AS actual_price,
    
    -- Clean Discount: Remove '%' symbol, convert to DECIMAL(5,2)
    CAST(REPLACE(Discount, '%', '') AS DECIMAL(5,2)) AS discount,
    
    -- Clean Rating: Convert '|' pipe symbol and empty strings to NULL
    CASE 
        WHEN Rating = '|' OR Rating = '' OR Rating IS NULL THEN NULL
        ELSE CAST(Rating AS DECIMAL(3,1))
    END AS rating,
    
    -- Clean Rating_Count: Remove commas, convert empty strings to NULL
    CASE 
        WHEN Rating_Count = '' OR Rating_Count IS NULL THEN NULL
        ELSE CAST(REPLACE(Rating_Count, ',', '') AS UNSIGNED)
    END AS rating_count,
    
    TRIM(Region) AS region,
    TRIM(Sales_Channel) AS sales_channel,
    TRIM(Customer_Segment) AS customer_segment,
    CAST(Quantity AS UNSIGNED) AS quantity,
    CAST(Revenue AS DECIMAL(12,2)) AS revenue,
    CAST(Profit AS DECIMAL(12,2)) AS profit
FROM staging_amazon_sales
WHERE Product_Name IS NOT NULL AND Product_Name != '';

-- =====================================================================================
-- 3. POPULATE NORMALIZED STAR SCHEMA DIMENSIONS & FACT TABLE
-- =====================================================================================

-- Step 3.1: Populate Category Dimension
INSERT IGNORE INTO dim_category (category_name, main_department)
SELECT DISTINCT 
    category AS category_name,
    SUBSTRING_INDEX(category, '|', 1) AS main_department
FROM sales_data
ORDER BY category_name;

-- Step 3.2: Populate Region Dimension
INSERT IGNORE INTO dim_region (region_name)
SELECT DISTINCT region FROM sales_data ORDER BY region;

-- Step 3.3: Populate Sales Channel Dimension
INSERT IGNORE INTO dim_channel (channel_name, channel_type)
SELECT DISTINCT sales_channel, 
       CASE 
           WHEN sales_channel = 'Online' THEN 'Digital Direct'
           WHEN sales_channel = 'Marketplace' THEN 'Third-Party Platform'
           ELSE 'Physical Retail'
       END AS channel_type
FROM sales_data 
ORDER BY sales_channel;

-- Step 3.4: Populate Customer Segment Dimension
INSERT IGNORE INTO dim_segment (segment_name)
SELECT DISTINCT customer_segment FROM sales_data ORDER BY customer_segment;

-- Step 3.5: Populate Product Dimension (Master catalog per distinct product)
INSERT IGNORE INTO dim_product (product_name, category_id, actual_price, discount, rating, rating_count)
SELECT 
    s.product_name,
    c.category_id,
    MAX(s.actual_price) AS actual_price,
    AVG(s.discount) AS discount,
    AVG(s.rating) AS rating,
    MAX(s.rating_count) AS rating_count
FROM sales_data s
JOIN dim_category c ON s.category = c.category_name
GROUP BY s.product_name, c.category_id;

-- Step 3.6: Populate Fact Sales Table
TRUNCATE TABLE fact_sales;

INSERT INTO fact_sales (product_id, category_id, region_id, channel_id, segment_id, quantity, revenue, profit)
SELECT 
    p.product_id,
    c.category_id,
    r.region_id,
    ch.channel_id,
    seg.segment_id,
    s.quantity,
    s.revenue,
    s.profit
FROM sales_data s
JOIN dim_product p ON s.product_name = p.product_name
JOIN dim_category c ON s.category = c.category_name
JOIN dim_region r ON s.region = r.region_name
JOIN dim_channel ch ON s.sales_channel = ch.channel_name
JOIN dim_segment seg ON s.customer_segment = seg.segment_name;

-- =====================================================================================
-- 4. ETL AUDIT & VERIFICATION QUERIES
-- =====================================================================================

-- Total Record Count Check
SELECT 
    (SELECT COUNT(*) FROM staging_amazon_sales) AS raw_staging_rows,
    (SELECT COUNT(*) FROM sales_data) AS cleaned_sales_rows,
    (SELECT COUNT(*) FROM fact_sales) AS fact_sales_rows;

-- Dimension Counts Check
SELECT 
    (SELECT COUNT(*) FROM dim_category) AS total_categories,
    (SELECT COUNT(*) FROM dim_product) AS unique_products,
    (SELECT COUNT(*) FROM dim_region) AS total_regions,
    (SELECT COUNT(*) FROM dim_channel) AS total_channels,
    (SELECT COUNT(*) FROM dim_segment) AS total_segments;

-- Verification of Cleaning Transformations
SELECT 
    COUNT(*) AS total_rows,
    COUNT(rating) AS valid_ratings,
    SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END) AS null_ratings_cleaned,
    COUNT(rating_count) AS valid_rating_counts,
    SUM(CASE WHEN rating_count IS NULL THEN 1 ELSE 0 END) AS null_rating_counts_cleaned,
    MIN(actual_price) AS min_price,
    MAX(actual_price) AS max_price,
    MIN(discount) AS min_discount,
    MAX(discount) AS max_discount
FROM sales_data;
