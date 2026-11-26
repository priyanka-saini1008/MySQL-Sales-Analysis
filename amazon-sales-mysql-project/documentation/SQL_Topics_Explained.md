# Comprehensive SQL Topics Reference Guide: MySQL 8.0 CE

This guide provides deep technical explanations of all SQL concepts, architectural patterns, and analytical tools implemented in the **Amazon Sales Analysis Project**. It is structured to serve as both an engineering reference manual and an interview preparation guide.

---

## 1. SQL Language Subsets & Architecture

SQL commands are categorized into five fundamental functional subsets:

| Subset | Name | Commands in Project | Architectural Role |
|:---|:---|:---|:---|
| **DDL** | Data Definition Language | `CREATE`, `ALTER`, `DROP`, `TRUNCATE` | Defines, modifies, and removes database structure and metadata |
| **DML** | Data Manipulation Language | `INSERT`, `UPDATE`, `DELETE` | Manages and modifies the data tuples stored inside relations |
| **DQL** | Data Query Language | `SELECT`, `WITH` | Reads, filters, aggregates, and transforms data for analytical retrieval |
| **TCL** | Transaction Control Language | `START TRANSACTION`, `COMMIT`, `ROLLBACK`, `SAVEPOINT` | Controls transactional atomicity and ACID durability |
| **DCL** | Data Control Language | `GRANT`, `REVOKE` | Manages security privileges and role-based access control |

---

## 2. Staging vs Production vs Dimensional Star Schema

### A. The Two-Tier Ingestion Pattern
In production analytics, directly loading dirty, non-standardized external CSV files into strict relational tables frequently leads to runtime crashes, type errors, or truncation. 
To resolve this, we employ a two-tier ingestion pattern:
1. **Raw Staging Table (`staging_amazon_sales`)**:
   - Uses permissive data types (`TEXT`, `VARCHAR`) to absorb uncleaned text without failure.
   - Preserves currency symbols (`₹`), percentage signs (`%`), comma groupings (`7,333`), and dirty artifacts (`'|'`).
2. **Cleaned Analytical Table (`sales_data`)**:
   - Enforces strict data types (`DECIMAL(10,2)`, `DECIMAL(3,1)`, `INT`, `VARCHAR`).
   - Implements domain-integrity `CHECK` constraints (e.g. `actual_price > 0`, `rating BETWEEN 0 AND 5`).
   - Features a surrogate primary key (`sale_id AUTO_INCREMENT`).

### B. Star Schema Dimensional Modeling
For scalable enterprise business intelligence, the denormalized dataset is modeled into a Kimball-style **Star Schema**:
- **Fact Table (`fact_sales`)**: Contains numeric metrics and business measures (`quantity`, `revenue`, `profit`) along with foreign key pointers to all dimensions.
- **Dimension Tables**: Provide descriptive context:
  - `dim_product`: Product catalog master data (`product_id`, `product_name`, `category_id`, `actual_price`, `rating`).
  - `dim_category`: Category taxonomy hierarchy and root departments (`category_id`, `category_name`, `main_department`).
  - `dim_region`: Geographic operating zones (`region_id`, `region_name`).
  - `dim_channel`: Sales channels and distribution types (`channel_id`, `channel_name`, `channel_type`).
  - `dim_segment`: Target customer classifications (`segment_id`, `segment_name`).

---

## 3. Logical Query Processing Order in SQL

A common point of confusion for beginners is that SQL queries are **not** executed from top to bottom in the order they are written. Understanding the internal logical execution order is crucial for writing efficient queries and avoiding errors (such as trying to use a column alias created in `SELECT` inside a `WHERE` clause):

```
1. FROM        (Identify, join, and load source tables)
2. ON          (Apply join conditions)
3. JOIN        (Execute relational joins)
4. WHERE       (Filter individual row records before aggregation)
5. GROUP BY    (Group remaining rows into aggregated buckets)
6. HAVING      (Filter aggregated groups)
7. SELECT      (Evaluate expressions, projections, and column aliases)
8. DISTINCT    (Eliminate duplicate output rows)
9. ORDER BY    (Sort resulting dataset)
10. LIMIT/OFFSET (Page and restrict returned record count)
```

---

## 4. Basic SQL Operations & Filtering Mechanics

### A. SARGability (Search Argument Able)
Writing filters in the `WHERE` clause that allow the database engine to use indexes rather than scanning the entire table is called **SARGability**.
- **Non-SARGable (Avoid)**: `WHERE UPPER(region) = 'WEST'` (Forces a full table scan because the function must run on every row).
- **SARGable (Preferred)**: `WHERE region = 'West'` (Direct B-tree index lookup).

### B. Pattern Matching with `LIKE`
- `%` matches zero or more characters.
- `_` matches exactly one character.
- Example: `WHERE product_name LIKE 'Samsung%'` matches all Samsung products and can utilize a prefix B-tree index.

---

## 5. Aggregate Functions & The `HAVING` Clause

Aggregate functions compute a single summary value from a set of rows:
- `COUNT(*)` counts all rows including NULLs.
- `COUNT(column_name)` counts non-null occurrences of that column.
- `SUM()`, `AVG()`, `MIN()`, `MAX()` ignore NULL values.

### `WHERE` vs `HAVING`
- **`WHERE`**: Filters individual base rows **before** any aggregation takes place. Cannot reference aggregate functions like `SUM()` or `COUNT()`.
- **`HAVING`**: Filters grouped summary buckets **after** `GROUP BY` aggregation has completed.

---

## 6. Subqueries Architecture

A subquery is a `SELECT` query nested inside another query.

### A. Classification by Cardinality
1. **Scalar / Single-Row Subquery**: Returns at most 1 row and 1 column. Can be used with comparison operators (`=`, `>`, `<`, `<=`, `>=`).
2. **Multi-Row Subquery**: Returns multiple rows and 1 column. Evaluated using operators:
   - `IN`: Matches any value in the list.
   - `> ANY`: Matches if greater than the minimum value in the subquery.
   - `> ALL`: Matches only if greater than the maximum value in the subquery.

### B. Classification by Dependency
1. **Independent Subquery**: Evaluates once globally; its result is passed to the outer query.
2. **Correlated Subquery**: References one or more columns from the outer query row. It re-evaluates for **each row** processed by the outer query.
   - Example: Finding products whose profit exceeds the average profit of *their own category*.

### C. `EXISTS` vs `IN` Performance
- `IN` gathers all values from the subquery into memory before performing the comparison.
- `EXISTS` tests for the presence of matching rows. It uses **short-circuit evaluation**—as soon as a single match is found, it returns `TRUE` immediately without scanning further rows.

---

## 7. Relational Joins

Relational joins combine columns from one or more tables based on common keys:

```
+---------------+-----------------------------------------------------------------+
| Join Type     | Description                                                     |
+---------------+-----------------------------------------------------------------+
| INNER JOIN    | Returns rows where there is an exact match in both tables.      |
| LEFT JOIN     | Returns all rows from the left table and matched right rows.    |
| RIGHT JOIN    | Returns all rows from the right table and matched left rows.    |
| CROSS JOIN    | Cartesian product; combines every left row with every right row.|
| SELF JOIN     | A table joined with itself to evaluate intra-table comparisons. |
+---------------+-----------------------------------------------------------------+
```

### The Anti-Join Pattern
To find master records that have never appeared in a transaction, use a `LEFT JOIN` combined with `WHERE right_table.key IS NULL`:
```sql
SELECT p.product_name 
FROM dim_product p
LEFT JOIN fact_sales f ON p.product_id = f.product_id
WHERE f.fact_sale_id IS NULL;
```

---

## 8. Window Functions (Analytic SQL)

Unlike `GROUP BY`, which collapses individual rows into a single summary row, **Window Functions** compute aggregate or ranking values across a set of rows while **retaining the identity and detail of every individual row**.

### A. Window Function Components
```sql
FUNCTION() OVER (
    PARTITION BY partition_col
    ORDER BY sort_col
    ROWS BETWEEN frame_start AND frame_end
)
```
- **`OVER()`**: Declares that the function operates as a window function.
- **`PARTITION BY`**: Divides rows into independent groups (similar to `GROUP BY`, but without row collapse).
- **`ORDER BY`**: Dictates the sorting sequence within each partition.
- **Window Framing (`ROWS BETWEEN ...`)**: Controls the exact boundary of rows considered relative to the current row.

### B. Ranking Functions Comparison
- `ROW_NUMBER()`: Assigns a strict sequential integer (1, 2, 3, 4...) with no ties.
- `RANK()`: Assigns identical ranks to ties, but **skips** ranks following ties (e.g., 1, 2, 2, 4).
- `DENSE_RANK()`: Assigns identical ranks to ties, with **no gaps** (e.g., 1, 2, 2, 3).
- `NTILE(n)`: Divides the sorted partition into `n` equal buckets (e.g. `NTILE(4)` for quartiles).

### C. Navigational Functions
- `LAG(col, offset)`: Retrieves a value from `offset` rows before the current row.
- `LEAD(col, offset)`: Retrieves a value from `offset` rows after the current row.
- `FIRST_VALUE(col)`: Retrieves the first value in the current window frame.
- `LAST_VALUE(col)`: Retrieves the last value in the window frame.
  > **Crucial Window Frame Note**: The default frame is `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`. Under this default, `LAST_VALUE()` will stop at the current row! To look at the true end of the partition, you must specify:
  > `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.

---

## 9. Common Table Expressions (CTEs)

A CTE is a named temporary result set defined within the execution scope of a single `SELECT`, `INSERT`, `UPDATE`, or `DELETE` statement using the `WITH` clause.

### Benefits over Subqueries:
1. **Readability**: Deconstructs complex nested logic into linear, readable steps.
2. **Reusability**: A single CTE can be referenced multiple times within the outer query.
3. **Modularity**: Enables easy unit-testing of individual analytical pipeline stages.

### Recursive CTEs
Recursive CTEs repeatedly execute an anchor member and a recursive member until a termination condition is reached:
```sql
WITH RECURSIVE sequence_generator AS (
    SELECT 1 AS n              -- Anchor Member
    UNION ALL
    SELECT n + 1 FROM sequence_generator WHERE n < 10 -- Recursive Member
)
SELECT * FROM sequence_generator;
```

---

## 10. Conditional Functions & NULL Handling

- **`CASE WHEN`**: Standard ANSI SQL conditional branching (supports both Searched and Simple formats).
- **`IF(expr, true_val, false_val)`**: Compact MySQL ternary function.
- **`IFNULL(expr1, expr2)`**: Returns `expr2` if `expr1` is NULL.
- **`COALESCE(val1, val2, ... valN)`**: ANSI-compliant function returning the first non-NULL expression in a list.
- **`NULLIF(expr1, expr2)`**: Returns NULL if `expr1 = expr2`; otherwise returns `expr1`. Widely used to prevent division-by-zero errors: `revenue / NULLIF(quantity, 0)`.

---

## 11. Database Views & Indexing Strategy

### A. Database Views
A View is a stored virtual table defined by a SQL query. 
- **Security**: Masks sensitive columns from unauthorized users.
- **Simplicity**: Abstracts away complex multi-table joins for business analysts.
- **Consistency**: Standardizes enterprise KPI definitions across the organization.

### B. B-Tree Indexes & Execution Plan Optimization
An index is an auxiliary data structure (typically a balanced B-Tree) that enables rapid retrieval of rows without scanning the entire underlying table.
- **Single-Column Index**: Created on frequently filtered columns (`region`, `category`).
- **Composite Index**: An index on multiple columns, e.g. `(category, revenue DESC)`.
  - **Leftmost Prefix Rule**: A composite index on `(A, B)` can accelerate queries searching on `A` alone or `A AND B`, but **cannot** accelerate queries searching on `B` alone.
- **EXPLAIN Analysis**: Inspecting query execution plans:
  - `type: ALL` -> Full table scan (slow on large datasets).
  - `type: ref` or `range` -> Index range scan (efficient).
  - `type: const` -> Single-row primary key lookup (optimal).

---

## 12. Stored Procedures and User-Defined Functions

| Feature | Stored Procedure (`PROCEDURE`) | User-Defined Function (`FUNCTION`) |
|:---|:---|:---|
| Invocation | Called via `CALL procedure_name()` | Invoked directly within SQL statements (`SELECT fn()`) |
| Return Value | Does not return a value directly (uses `OUT` parameters) | Must return exactly one scalar value |
| Transaction Support | Can manage transactions (`COMMIT`, `ROLLBACK`) | Cannot execute transactions |
| Use Case | Multi-step batch operations, operational scripts | Reusable business calculations (e.g. margin %) |

### The `DELIMITER` Command
In MySQL Workbench, SQL statements are separated by semicolons (`;`). Because stored procedure and function definitions contain multiple internal semicolons within their `BEGIN ... END` block, we must temporarily change the statement delimiter (e.g., to `//` or `$$`) so that MySQL does not terminate compilation prematurely:
```sql
DELIMITER //
CREATE PROCEDURE example_proc()
BEGIN
    SELECT 1;
END //
DELIMITER ;
```

---

## 13. Transactions & ACID Concurrency Control

A transaction is a logical unit of database work executed reliably according to the four **ACID** guarantees:
1. **Atomicity**: "All or nothing." If any statement fails, the entire transaction is rolled back.
2. **Consistency**: The database transitions only between valid states conforming to all schema constraints.
3. **Isolation**: Concurrent transactions cannot observe each other's intermediate uncommitted states.
4. **Durability**: Once committed, changes survive system crashes and power failures via the Write-Ahead Log (WAL / Redo Log).

### Key Commands:
- `START TRANSACTION`: Initiates a transactional block.
- `COMMIT`: Permanently saves all changes made during the transaction.
- `ROLLBACK`: Completely reverts all changes back to the start of the transaction.
- `SAVEPOINT name`: Sets a checkpoint to enable partial rollbacks via `ROLLBACK TO SAVEPOINT name`.

---

## 14. Deep-Dive Comparison: `DELETE` vs `TRUNCATE` vs `DROP`

```
+--------------------+--------------------------------+--------------------------------+--------------------------------+
| Feature            | DELETE                         | TRUNCATE                       | DROP                           |
+--------------------+--------------------------------+--------------------------------+--------------------------------+
| SQL Category       | DML                            | DDL                            | DDL                            |
| Target             | Specific rows (or all rows)    | All rows in table              | Entire table object            |
| WHERE Clause       | YES                            | NO                             | NO                             |
| Table Schema       | Preserved                      | Preserved                      | Destroyed                      |
| AUTO_INCREMENT     | Kept at current value          | Reset to 1 (seed)              | Destroyed                      |
| Rollback Support   | YES (inside transaction)       | NO (Implicit commit)           | NO (Implicit commit)           |
| Performance        | Slower (Row-level logging)     | Extremely Fast (Page drop)     | Instant                        |
| Storage Reclaim    | Pages retained for reuse       | Pages deallocated immediately  | All storage freed              |
+--------------------+--------------------------------+--------------------------------+--------------------------------+
```
