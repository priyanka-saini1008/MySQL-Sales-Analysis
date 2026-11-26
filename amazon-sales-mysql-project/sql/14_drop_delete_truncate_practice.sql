-- =====================================================================================
-- SCRIPT 14: DELETE, TRUNCATE, AND DROP PRACTICAL COMPARISON LAB
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Mastery of SQL Data Removal Commands: DELETE vs TRUNCATE vs DROP.
--   Provides in-depth architectural comparisons:
--     - Purpose & Classification (DML vs DDL)
--     - WHERE clause support
--     - Table structure preservation
--     - AUTO_INCREMENT counter behavior
--     - Transaction logging, execution performance, and ROLLBACK support
--     - When to use each command in enterprise engineering
--   All tests are conducted strictly on isolated practice tables.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- ARCHITECTURAL COMPARISON MATRIX
-- =====================================================================================
/*
+--------------------+--------------------------------+--------------------------------+--------------------------------+
| Feature            | DELETE                         | TRUNCATE                       | DROP                           |
+--------------------+--------------------------------+--------------------------------+--------------------------------+
| Command Type       | DML (Data Manipulation)        | DDL (Data Definition)          | DDL (Data Definition)          |
| Scope              | Specific rows or all rows      | All rows (Whole table emptied) | Entire table deleted           |
| WHERE Clause       | YES (Supports row filtering)   | NO (All rows deleted)          | NO (N/A)                       |
| Structure Retained | YES (Schema stays intact)      | YES (Schema stays intact)      | NO (Table object is destroyed) |
| AUTO_INCREMENT     | RETAINS current counter value  | RESETS counter to 1 (seed)     | DESTROYED with table           |
| Performance        | Slower (Row-by-row logging)    | Ultra-Fast (Deallocates pages) | Instant (Drops metadata/files) |
| Rollback Support   | YES (Inside transaction)       | NO (Implicit auto-commit)      | NO (Implicit auto-commit)      |
| Space Deallocation | Space often held for reuse     | Deallocates data pages         | Reclaims all storage           |
| Best Use Case      | Targeted row removal           | Fast wipe of temporary/staging | Deprecating unused tables      |
+--------------------+--------------------------------+--------------------------------+--------------------------------+
*/

-- =====================================================================================
-- 1. LAB SETUP: CREATE THREE IDENTICAL PRACTICE TABLES
-- =====================================================================================

DROP TABLE IF EXISTS practice_lab_delete;
CREATE TABLE practice_lab_delete (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(255),
    revenue DECIMAL(10,2)
) ENGINE=InnoDB;

DROP TABLE IF EXISTS practice_lab_truncate;
CREATE TABLE practice_lab_truncate LIKE practice_lab_delete;

DROP TABLE IF EXISTS practice_lab_drop;
CREATE TABLE practice_lab_drop LIKE practice_lab_delete;

-- Seed each table with 3 sample rows
INSERT INTO practice_lab_delete (product_name, revenue) VALUES 
('USB-C Cable', 799.00), ('Wireless Mouse', 1299.00), ('Mechanical Keyboard', 4599.00);

INSERT INTO practice_lab_truncate (product_name, revenue) VALUES 
('USB-C Cable', 799.00), ('Wireless Mouse', 1299.00), ('Mechanical Keyboard', 4599.00);

INSERT INTO practice_lab_drop (product_name, revenue) VALUES 
('USB-C Cable', 799.00), ('Wireless Mouse', 1299.00), ('Mechanical Keyboard', 4599.00);

-- Confirm initial states
SELECT 'DELETE LAB' AS lab_table, id, product_name, revenue FROM practice_lab_delete;
SELECT 'TRUNCATE LAB' AS lab_table, id, product_name, revenue FROM practice_lab_truncate;
SELECT 'DROP LAB' AS lab_table, id, product_name, revenue FROM practice_lab_drop;

-- =====================================================================================
-- 2. PRACTICAL EXPERIMENT 1: DELETE DEMONSTRATION
-- =====================================================================================
-- Characteristics demonstrated:
-- 1. Row-level filtering via WHERE clause
-- 2. Transaction rollback capability
-- 3. AUTO_INCREMENT counter preservation

-- Test 2.1: Transaction Rollback with DELETE
START TRANSACTION;
DELETE FROM practice_lab_delete WHERE revenue < 1000.00;
-- Row 1 (USB-C Cable) is deleted inside transaction
SELECT * FROM practice_lab_delete;
-- Undo delete
ROLLBACK;
-- USB-C Cable is restored!
SELECT * FROM practice_lab_delete;

-- Test 2.2: Permanent DELETE & AUTO_INCREMENT Check
DELETE FROM practice_lab_delete WHERE id = 3;
-- Insert a new item: Notice id becomes 4 (does NOT reuse id 3)
INSERT INTO practice_lab_delete (product_name, revenue) VALUES ('Gaming Headset', 2999.00);
SELECT * FROM practice_lab_delete;

-- Delete all rows without WHERE
DELETE FROM practice_lab_delete;
-- Table is empty
SELECT COUNT(*) AS row_count FROM practice_lab_delete;
-- Insert new row: Notice AUTO_INCREMENT continues from 5, NOT 1!
INSERT INTO practice_lab_delete (product_name, revenue) VALUES ('Webcam Full HD', 1999.00);
SELECT * FROM practice_lab_delete; -- id = 5

-- =====================================================================================
-- 3. PRACTICAL EXPERIMENT 2: TRUNCATE DEMONSTRATION
-- =====================================================================================
-- Characteristics demonstrated:
-- 1. Fast page deallocation
-- 2. Resets AUTO_INCREMENT counter back to 1
-- 3. Cannot be rolled back (Implicit DDL commit)

TRUNCATE TABLE practice_lab_truncate;

-- Confirm table structure still exists but has 0 rows
SELECT COUNT(*) AS row_count FROM practice_lab_truncate;
DESCRIBE practice_lab_truncate;

-- Insert a new record after TRUNCATE
INSERT INTO practice_lab_truncate (product_name, revenue) VALUES ('Smart Watch Series 9', 24999.00);

-- Notice: AUTO_INCREMENT was reset; new record has id = 1!
SELECT * FROM practice_lab_truncate;

-- =====================================================================================
-- 4. PRACTICAL EXPERIMENT 3: DROP DEMONSTRATION
-- =====================================================================================
-- Characteristics demonstrated:
-- 1. Permanently removes both table data AND metadata definition
-- 2. Reclaims database schema catalog space
-- 3. Any subsequent SELECT will return Table doesn't exist error

DROP TABLE IF EXISTS practice_lab_drop;

-- Attempting to query practice_lab_drop will result in error:
-- Error Code: 1146. Table 'amazon_sales_project.practice_lab_drop' doesn't exist
-- SELECT * FROM practice_lab_drop;

-- Verify deletion from information_schema
SELECT 
    table_name, 
    table_rows, 
    data_length
FROM information_schema.tables
WHERE table_schema = 'amazon_sales_project'
  AND table_name IN ('practice_lab_delete', 'practice_lab_truncate', 'practice_lab_drop');

-- =====================================================================================
-- 5. SUMMARY RECOMMENDATIONS: WHEN TO USE WHAT
-- =====================================================================================
/*
 - USE `DELETE` WHEN:
     * You need to delete specific rows matching a condition (e.g. cancelled orders).
     * You need to ensure the deletion can be rolled back if an error occurs.
     * You are operating in an OLTP application with referential cascade rules.
 
 - USE `TRUNCATE` WHEN:
     * You need to quickly purge all data from a temporary, staging, or log table.
     * You want the AUTO_INCREMENT identity column reset back to 1.
     * High performance is needed (TRUNCATE bypasses row-level redo/undo logging).
 
 - USE `DROP` WHEN:
     * An entire table, view, or schema is deprecated and permanently no longer needed.
     * You are tearing down test fixtures or cleaning up temporary migration tables.
*/

-- Cleanup practice tables
DROP TABLE IF EXISTS practice_lab_delete;
DROP TABLE IF EXISTS practice_lab_truncate;
