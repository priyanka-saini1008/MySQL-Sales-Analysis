-- =====================================================================================
-- SCRIPT 11: TRANSACTIONS AND ACID CONCURRENCY CONTROL
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Mastery of Relational Transaction Management (ACID Properties) in MySQL 8.0:
--     - START TRANSACTION / BEGIN
--     - COMMIT (Permanent persistence)
--     - ROLLBACK (State restoration on error or validation failure)
--     - SAVEPOINT and ROLLBACK TO SAVEPOINT (Partial rollbacks)
--     - Autocommit behavior management
--   Demonstrated safely on an isolated transactional practice table.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- 1. SETUP TRANSACTION PRACTICE ENVIRONMENT
-- =====================================================================================
DROP TABLE IF EXISTS practice_transactions;
CREATE TABLE practice_transactions (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    product_name VARCHAR(255) NOT NULL,
    quantity INT NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    order_status VARCHAR(50) NOT NULL DEFAULT 'PENDING'
) ENGINE=InnoDB;

-- Seed initial test records
INSERT INTO practice_transactions (product_name, quantity, price, order_status) VALUES
('Amazon Echo Dot 5th Gen', 2, 4499.00, 'COMPLETED'),
('Fire TV Stick 4K Max', 1, 6499.00, 'COMPLETED'),
('Kindle Paperwhite 16GB', 1, 14999.00, 'PROCESSING');

SELECT * FROM practice_transactions;

-- =====================================================================================
-- 2. BASIC TRANSACTION: COMMIT DEMONSTRATION
-- =====================================================================================
-- Explanation: All DML statements executed inside START TRANSACTION become permanently
-- written to the database engine upon executing COMMIT.

START TRANSACTION;

-- Insert a new customer order
INSERT INTO practice_transactions (product_name, quantity, price, order_status)
VALUES ('Sony WH-1000XM5 Headphones', 1, 29990.00, 'CONFIRMED');

-- Update status of pending orders
UPDATE practice_transactions
SET order_status = 'SHIPPED'
WHERE product_name = 'Kindle Paperwhite 16GB';

-- Commit all changes atomically
COMMIT;

-- Verify changes persisted
SELECT * FROM practice_transactions;

-- =====================================================================================
-- 3. TRANSACTION WITH ROLLBACK (ERROR RECOVERY SIMULATION)
-- =====================================================================================
-- Explanation: If an invalid operation or business logic violation occurs, executing
-- ROLLBACK completely reverses all pending changes made in the transaction session.

START TRANSACTION;

-- Legitimate update
UPDATE practice_transactions
SET order_status = 'CANCELLED'
WHERE product_name = 'Fire TV Stick 4K Max';

-- Erroneous operation (Accidental mass update without proper WHERE clause)
UPDATE practice_transactions
SET price = 0.00;

-- Preview state inside transaction prior to rollback
SELECT * FROM practice_transactions;

-- Revert the erroneous update entirely!
ROLLBACK;

-- Verify that prices and statuses are restored to their pre-transaction values
SELECT * FROM practice_transactions;

-- =====================================================================================
-- 4. SAVEPOINTS: PARTIAL TRANSACTION ROLLBACK
-- =====================================================================================
-- Explanation: SAVEPOINT allows setting markers within a transaction. You can selectively
-- rollback to a specific savepoint without discarding earlier valid operations.

START TRANSACTION;

-- Operation Step 1: Successful insertion
INSERT INTO practice_transactions (product_name, quantity, price, order_status)
VALUES ('Apple iPad Air M2', 1, 59900.00, 'CONFIRMED');

-- Set Savepoint Alpha
SAVEPOINT savepoint_order_inserted;

-- Operation Step 2: Risky price adjustment
UPDATE practice_transactions
SET price = price * 0.50
WHERE product_name = 'Apple iPad Air M2';

-- Set Savepoint Beta
SAVEPOINT savepoint_discount_applied;

-- Operation Step 3: Faulty operation detected
UPDATE practice_transactions
SET order_status = 'INVALID_STATUS_TEST'
WHERE order_id > 0;

-- Rollback ONLY Step 3 back to Savepoint Beta
ROLLBACK TO SAVEPOINT savepoint_discount_applied;

-- Verify state: iPad exists and discount is preserved, but mass status corruption is undone
SELECT * FROM practice_transactions;

-- Finalize and commit the valid operations
COMMIT;

-- Verify committed state
SELECT * FROM practice_transactions;

-- =====================================================================================
-- 5. CLEANUP TRANSACTION ENVIRONMENT
-- =====================================================================================
DROP TABLE IF EXISTS practice_transactions;
