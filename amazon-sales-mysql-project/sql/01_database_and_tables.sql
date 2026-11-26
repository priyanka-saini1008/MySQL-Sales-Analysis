-- =====================================================================================
-- SCRIPT 01: DATABASE AND TABLE CREATION
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE: 
--   1. Create the dedicated database `amazon_sales_project` with UTF-8 encoding.
--   2. Build a raw Staging Table (`staging_amazon_sales`) to ingest raw CSV text.
--   3. Build a Cleaned Production Table (`sales_data` / `amazon_sales_cleaned`)
--      with exact column mapping, PRIMARY KEY, NOT NULL, DEFAULT, and CHECK constraints.
--   4. Build a Normalized Dimensional Star Schema (`dim_product`, `dim_category`,
--      `dim_region`, `dim_channel`, `dim_segment`, `fact_sales`) with FOREIGN KEYs.
--   5. Provide sample INSERT statements demonstrating constraint enforcement.
-- =====================================================================================

-- Step 1: Create Database
DROP DATABASE IF EXISTS amazon_sales_project;
CREATE DATABASE amazon_sales_project
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE amazon_sales_project;

-- Verify Database Context
SELECT DATABASE() AS active_database;

-- =====================================================================================
-- 1. RAW STAGING TABLE (For messy CSV ingestion)
-- =====================================================================================
-- Purpose: Ingest messy raw CSV strings without data type conversion errors.
-- Actual CSV characteristics accommodated:
--   - Actual_Price contains currency symbol '₹' and commas (e.g., '₹20,999')
--   - Discount contains '%' symbol (e.g., '75%')
--   - Rating contains invalid characters like '|'
--   - Rating_Count contains commas (e.g., '7,333') and empty strings
--   - Product_Name can exceed 255 characters (max observed length: 485 characters)
DROP TABLE IF EXISTS staging_amazon_sales;
CREATE TABLE staging_amazon_sales (
    raw_id INT AUTO_INCREMENT PRIMARY KEY,
    Product_Name TEXT,
    Category VARCHAR(255),
    Actual_Price VARCHAR(50),
    Discount VARCHAR(20),
    Rating VARCHAR(20),
    Rating_Count VARCHAR(50),
    Region VARCHAR(50),
    Sales_Channel VARCHAR(50),
    Customer_Segment VARCHAR(50),
    Quantity VARCHAR(20),
    Revenue VARCHAR(50),
    Profit VARCHAR(50),
    imported_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- =====================================================================================
-- 2. CLEANED PRODUCTION ANALYTICAL TABLE (`sales_data`)
-- =====================================================================================
-- Purpose: Primary analytical table with sanitized data types, constraints, and indexes.
-- Preserves all original column names and objectives from the original project.
DROP TABLE IF EXISTS sales_data;
CREATE TABLE sales_data (
    sale_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(500) NOT NULL,
    category VARCHAR(255) NOT NULL,
    actual_price DECIMAL(10,2) NOT NULL,
    discount DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    rating DECIMAL(3,1) NULL,
    rating_count INT NULL,
    region VARCHAR(50) NOT NULL,
    sales_channel VARCHAR(50) NOT NULL,
    customer_segment VARCHAR(50) NOT NULL,
    quantity INT NOT NULL,
    revenue DECIMAL(12,2) NOT NULL,
    profit DECIMAL(12,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Business Domain & Integrity CHECK Constraints
    CONSTRAINT chk_sales_price CHECK (actual_price > 0),
    CONSTRAINT chk_sales_discount CHECK (discount >= 0.00 AND discount <= 100.00),
    CONSTRAINT chk_sales_rating CHECK (rating IS NULL OR (rating >= 0.0 AND rating <= 5.0)),
    CONSTRAINT chk_sales_rating_count CHECK (rating_count IS NULL OR rating_count >= 0),
    CONSTRAINT chk_sales_quantity CHECK (quantity > 0),
    CONSTRAINT chk_sales_revenue CHECK (revenue >= 0.00),
    CONSTRAINT chk_sales_region CHECK (region IN ('East', 'North', 'South', 'West')),
    CONSTRAINT chk_sales_channel CHECK (sales_channel IN ('Offline', 'Marketplace', 'Online')),
    CONSTRAINT chk_sales_segment CHECK (customer_segment IN ('Consumer', 'Corporate', 'Small Business'))
) ENGINE=InnoDB;

-- Alias view so users can reference either `sales_data` or `amazon_sales_cleaned`
CREATE OR REPLACE VIEW amazon_sales_cleaned AS 
SELECT * FROM sales_data;

-- =====================================================================================
-- 3. NORMALIZED DIMENSIONAL STAR SCHEMA TABLES (FOR ADVANCED JOINS & MODELING)
-- =====================================================================================

-- Dimension 1: Category Dimension
DROP TABLE IF EXISTS dim_category;
CREATE TABLE dim_category (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(255) NOT NULL,
    main_department VARCHAR(100) NULL,
    CONSTRAINT uq_category_name UNIQUE (category_name)
) ENGINE=InnoDB;

-- Dimension 2: Region Dimension
DROP TABLE IF EXISTS dim_region;
CREATE TABLE dim_region (
    region_id INT AUTO_INCREMENT PRIMARY KEY,
    region_name VARCHAR(50) NOT NULL,
    country VARCHAR(50) DEFAULT 'India',
    CONSTRAINT uq_region_name UNIQUE (region_name),
    CONSTRAINT chk_dim_region CHECK (region_name IN ('East', 'North', 'South', 'West'))
) ENGINE=InnoDB;

-- Dimension 3: Sales Channel Dimension
DROP TABLE IF EXISTS dim_channel;
CREATE TABLE dim_channel (
    channel_id INT AUTO_INCREMENT PRIMARY KEY,
    channel_name VARCHAR(50) NOT NULL,
    channel_type VARCHAR(50) DEFAULT 'Direct',
    CONSTRAINT uq_channel_name UNIQUE (channel_name),
    CONSTRAINT chk_dim_channel CHECK (channel_name IN ('Offline', 'Marketplace', 'Online'))
) ENGINE=InnoDB;

-- Dimension 4: Customer Segment Dimension
DROP TABLE IF EXISTS dim_segment;
CREATE TABLE dim_segment (
    segment_id INT AUTO_INCREMENT PRIMARY KEY,
    segment_name VARCHAR(50) NOT NULL,
    CONSTRAINT uq_segment_name UNIQUE (segment_name),
    CONSTRAINT chk_dim_segment CHECK (segment_name IN ('Consumer', 'Corporate', 'Small Business'))
) ENGINE=InnoDB;

-- Dimension 5: Product Master Dimension
DROP TABLE IF EXISTS dim_product;
CREATE TABLE dim_product (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(500) NOT NULL,
    category_id INT NOT NULL,
    actual_price DECIMAL(10,2) NOT NULL,
    discount DECIMAL(5,2) NOT NULL DEFAULT 0.00,
    rating DECIMAL(3,1) NULL,
    rating_count INT NULL,
    CONSTRAINT uq_product_name UNIQUE (product_name),
    CONSTRAINT fk_prod_category FOREIGN KEY (category_id) REFERENCES dim_category(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Fact Table: Sales Fact Table
DROP TABLE IF EXISTS fact_sales;
CREATE TABLE fact_sales (
    fact_sale_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    category_id INT NOT NULL,
    region_id INT NOT NULL,
    channel_id INT NOT NULL,
    segment_id INT NOT NULL,
    quantity INT NOT NULL,
    revenue DECIMAL(12,2) NOT NULL,
    profit DECIMAL(12,2) NOT NULL,
    CONSTRAINT fk_fact_product FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fact_category FOREIGN KEY (category_id) REFERENCES dim_category(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fact_region FOREIGN KEY (region_id) REFERENCES dim_region(region_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fact_channel FOREIGN KEY (channel_id) REFERENCES dim_channel(channel_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_fact_segment FOREIGN KEY (segment_id) REFERENCES dim_segment(segment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================================
-- 4. DEMONSTRATION OF INSERT INTO ... VALUES
-- =====================================================================================

-- Sample insert into staging table demonstrating raw dirty formats
INSERT INTO staging_amazon_sales (
    Product_Name, Category, Actual_Price, Discount, Rating, Rating_Count, Region, Sales_Channel, Customer_Segment, Quantity, Revenue, Profit
) VALUES 
('CARECASE® Optical Bay 2nd Hard Drive Caddy, 9.5 mm CD/DVD Drive Slot for SSD and HDD', 'Computers&Accessories|Accessories&Peripherals|HardDriveAccessories|Caddies', '₹799', '75%', '4.1', '7,333', 'West', 'Marketplace', 'Consumer', '3', '13052.3', '3950.19'),
('Eureka Forbes car Vac 100 Watts Powerful Suction Vacuum Cleaner', 'Home&Kitchen|Kitchen&HomeAppliances|Vacuum,Cleaning&Ironing', '₹2,499', '16%', '|', '992', 'North', 'Offline', 'Consumer', '7', '14150.71', '2722.05');

-- Sample insert into cleaned table demonstrating clean types and constraint satisfaction
INSERT INTO sales_data (
    product_name, category, actual_price, discount, rating, rating_count, region, sales_channel, customer_segment, quantity, revenue, profit
) VALUES 
('CARECASE® Optical Bay 2nd Hard Drive Caddy, 9.5 mm CD/DVD Drive Slot for SSD and HDD', 'Computers&Accessories|Accessories&Peripherals|HardDriveAccessories|Caddies', 799.00, 75.00, 4.1, 7333, 'West', 'Marketplace', 'Consumer', 3, 13052.30, 3950.19),
('Eureka Forbes car Vac 100 Watts Powerful Suction Vacuum Cleaner', 'Home&Kitchen|Kitchen&HomeAppliances|Vacuum,Cleaning&Ironing', 2499.00, 16.00, NULL, 992, 'North', 'Offline', 'Consumer', 7, 14150.71, 2722.05);

-- Check inserted demonstration records
SELECT * FROM staging_amazon_sales LIMIT 2;
SELECT * FROM sales_data LIMIT 2;
