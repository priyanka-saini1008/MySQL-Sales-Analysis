# MySQL Workbench 8.0 CE & Server Setup Guide

This guide provides end-to-end instructions for configuring **MySQL Community Server 8.0** and **MySQL Workbench 8.0 CE** to run the complete **Amazon Sales Analysis Project**.

---

## 1. System Requirements

- **Database Engine**: MySQL Community Server 8.0 (8.0.28 or later recommended)
- **Client IDE**: MySQL Workbench 8.0 CE
- **Operating System**: Windows 10/11, macOS, or Linux
- **RAM**: Minimum 4 GB (8 GB+ recommended for large analytical queries)
- **Disk Space**: At least 500 MB free for database storage and indexes

---

## 2. MySQL Workbench Configuration

### A. Disable Safe Updates (Required for UPDATE & DELETE Scripts)
By default, MySQL Workbench blocks `UPDATE` and `DELETE` queries that do not include a primary key in the `WHERE` clause (Error Code: 1175).

To configure Workbench:
1. Open **MySQL Workbench**.
2. Go to the top menu: **Edit** -> **Preferences** (on macOS: **MySQLWorkbench** -> **Preferences**).
3. In the left navigation, select **SQL Editor**.
4. Scroll to the bottom and **uncheck** the box:
   `[ ] Safe Updates (rejects UPDATEs and DELETEs with no key in WHERE and LIMIT on SELECT)`
5. Click **OK**.
6. **Important**: Disconnect and reconnect to your database session (or restart Workbench) for the setting to take effect.

Alternatively, you can run this command at the beginning of any query tab:
```sql
SET SQL_SAFE_UPDATES = 0;
```

---

### B. Increase Query Timeout Limits
For complex multi-table joins or bulk data loading over 100,000 rows:
1. Go to **Edit** -> **Preferences** -> **SQL Editor**.
2. Set **DBMS connection read timeout interval (in seconds)** to `600`.
3. Set **MySQL Session -> Wait timeout** to `600`.
4. Click **OK**.

---

### C. Enable `local_infile` for Bulk Data Loading
To load data using `LOAD DATA LOCAL INFILE`:
1. In MySQL Workbench, edit your database connection:
   - Click the wrench icon next to MySQL Connections or right-click your connection -> **Edit Connection**.
   - Go to the **Advanced** tab.
   - In the **Others** box, append: `OPTIONAL_LOCAL_INFILE=1`
2. Connect to your server and run:
   ```sql
   SET GLOBAL local_infile = 1;
   ```

---

## 3. Dataset Loading Instructions

The project includes two reliable methods to load the 100,000-record dataset:

### Option 1: MySQL Workbench Table Data Import Wizard (Recommended for GUI Users)
1. Open and execute `sql/01_database_and_tables.sql`. This creates the database and the staging table `staging_amazon_sales`.
2. In the **Schemas** pane on the left, right-click `staging_amazon_sales` and select **Table Data Import Wizard**.
3. Browse and select the file:
   `amazon-sales-mysql-project/dataset/amazon_big_analyst_dataset.csv`
4. Choose **Use existing table** -> select `staging_amazon_sales`.
5. Verify column mappings (all columns map 1:1).
6. Click **Next** to start the import. (Import typically takes 60–90 seconds for 100,000 rows).
7. Once finished, open and execute `sql/02_data_import_and_cleaning.sql` to clean and populate `sales_data` and dimensional tables.

---

### Option 2: SQL Bulk Command (`LOAD DATA LOCAL INFILE`)
If `local_infile` is enabled, execute the bulk loading statement directly inside `sql/02_data_import_and_cleaning.sql`:

```sql
LOAD DATA LOCAL INFILE 'C:/Users/ThunderGod/Desktop/1 SQL/amazon-sales-mysql-project/dataset/amazon_big_analyst_dataset.csv'
INTO TABLE staging_amazon_sales
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' 
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(Product_Name, Category, Actual_Price, Discount, Rating, Rating_Count, Region, Sales_Channel, Customer_Segment, Quantity, Revenue, Profit);
```

---

## 4. Script Execution Order

Execute the SQL scripts in this exact sequence:

| Order | Script File | Execution Purpose |
|:---:|:---|:---|
| **01** | `sql/01_database_and_tables.sql` | Creates schema, staging, cleaned, and dimensional tables |
| **02** | `sql/02_data_import_and_cleaning.sql` | Transforms raw strings into sanitized numeric types and populates Star Schema |
| **03** | `sql/03_basic_sql.sql` | SELECT, filtering, aliases, sorting, pagination, DDL/DML practice |
| **04** | `sql/04_aggregate_functions.sql` | Aggregations, GROUP BY, HAVING, and executive KPI summaries |
| **05** | `sql/05_subqueries.sql` | Single-row, multi-row, correlated, nested, and derived subqueries |
| **06** | `sql/06_joins.sql` | INNER, LEFT, RIGHT, CROSS, and SELF JOINs on normalized star schema |
| **07** | `sql/07_window_functions.sql` | ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, FIRST/LAST_VALUE, NTILE |
| **08** | `sql/08_cte_and_case.sql` | CTEs, Recursive CTEs, CASE WHEN, IF, NULLIF, CAST, and String/Math functions |
| **09** | `sql/09_views_and_indexes.sql` | Creates 5 enterprise Views and B-tree indexes with EXPLAIN plans |
| **10** | `sql/10_stored_procedures_and_functions.sql` | Deploys deterministic UDF functions and parameterized procedures |
| **11** | `sql/11_transactions.sql` | ACID demonstration: COMMIT, ROLLBACK, SAVEPOINT |
| **12** | `sql/12_data_validation.sql` | Quality audits, domain checks, null checks, referential integrity |
| **13** | `sql/13_business_analysis.sql` | 35 strategic business questions with executive insights |
| **14** | `sql/14_drop_delete_truncate_practice.sql` | Deep-dive lab comparing DELETE, TRUNCATE, and DROP |

---

## 5. Troubleshooting Common MySQL Workbench Errors

### Error Code 1175: You are using safe update mode...
- **Fix**: Run `SET SQL_SAFE_UPDATES = 0;` or uncheck "Safe Updates" in Preferences as shown in Section 2A.

### Error Code 2068: LOAD DATA LOCAL INFILE file request rejected due to restrictions...
- **Fix**: The client or server has disabled local infile. Run `SET GLOBAL local_infile = 1;` and ensure `OPTIONAL_LOCAL_INFILE=1` is configured in your connection settings. Alternatively, use the Table Data Import Wizard.

### Error Code 1064: Syntax error near 'DELIMITER'
- **Cause**: Attempting to execute stored procedures without selecting the whole block or using a database tool that does not support `DELIMITER`.
- **Fix**: In MySQL Workbench, select the entire stored procedure block (from `DELIMITER //` down to `DELIMITER ;`) and click the Lightning icon (Execute Selection).

### Memory Limit / Client Out of Memory During Large Queries
- **Fix**: In MySQL Workbench preferences, go to **SQL Editor** -> **Query Results** -> adjust **Max. Field Size** and ensure **Limit Rows** is adjusted or unchecked when exporting full analytical results.
