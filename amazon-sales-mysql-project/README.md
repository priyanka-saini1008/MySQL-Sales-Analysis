# Amazon Sales Analysis: Complete Enterprise SQL Project (MySQL 8.0 CE)

[![MySQL 8.0 Compatible](https://img.shields.io/badge/MySQL-8.0%20CE-blue.svg)](https://dev.mysql.com/)
[![MySQL Workbench](https://img.shields.io/badge/IDE-MySQL%20Workbench%208.0%20CE-orange.svg)](https://dev.mysql.com/downloads/workbench/)
[![SQL Level](https://img.shields.io/badge/SQL%20Proficiency-Beginner%20to%20Advanced-green.svg)](#)
[![Dataset](https://img.shields.io/badge/Dataset-100%2C000%20Rows-purple.svg)](#)

---

## 1. Project Introduction

The **Amazon Sales Analysis Project** is a comprehensive, production-grade SQL analytics project developed for **MySQL Community Server 8.0** and **MySQL Workbench 8.0 CE**. 

Upgraded from an initial foundational SQL script, this project demonstrates end-to-end data analytics engineering: from raw text ingestion, dirty string sanitization, and star-schema dimensional modeling to advanced analytical window functions, common table expressions (CTEs), indexing optimization, stored procedures, deterministic functions, and ACID transactional concurrency.

Every query in this repository is strictly tailored to the real 100,000-record Amazon sales dataset, preserving original business logic while expanding capabilities into an interview-ready portfolio piece.

---

## 2. Project Objectives

1. **Production ETL Pipeline**: Build an automated data ingestion and cleaning pipeline handling currency symbols (`₹`), percentage signs (`%`), comma thousand-separators, and corrupted characters (`|`).
2. **Relational & Dimensional Modeling**: Transform raw transaction data into a normalized Kimball-style **Star Schema** with primary and foreign key constraints.
3. **Advanced Analytic SQL Mastery**: Implement and master the full suite of MySQL 8.0 **Window Functions** (`ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LEAD`, `LAG`, `FIRST_VALUE`, `LAST_VALUE`, `NTILE`) with custom window frame definitions.
4. **Procedural & Transactional Engineering**: Build parameterized stored procedures, scalar deterministic functions, and ACID transaction workflows with `SAVEPOINT` rollbacks.
5. **Executive Decision Support**: Answer **35 strategic business questions** delivering concrete managerial recommendations for pricing, inventory, logistics, and channel strategy.

---

## 3. Dataset Information

The project analyzes the real `amazon_big_analyst_dataset.csv` containing **100,000 transaction records** across 12 distinct attributes:

| Column Name | Raw CSV Format | Target MySQL Data Type | Description |
|:---|:---|:---|:---|
| `Product_Name` | Text string (max 485 chars) | `VARCHAR(500) NOT NULL` | Full commercial product title |
| `Category` | Hierarchical string (delimited by `\|`) | `VARCHAR(255) NOT NULL` | Category and department taxonomy |
| `Actual_Price` | Currency string with `₹` and commas (e.g. `₹20,999`) | `DECIMAL(10,2) NOT NULL` | Listed retail unit price in INR |
| `Discount` | Percentage string (e.g. `19%`) | `DECIMAL(5,2) NOT NULL` | Percentage discount applied |
| `Rating` | Decimal or corrupt character `\|` | `DECIMAL(3,1) NULL` | Average customer review score (0.0 to 5.0) |
| `Rating_Count` | Formatted number with commas (e.g. `"31,822"`) or blank | `INT NULL` | Total number of customer reviews submitted |
| `Region` | String (`East`, `North`, `South`, `West`) | `VARCHAR(50) NOT NULL` | Geographic delivery region |
| `Sales_Channel` | String (`Offline`, `Marketplace`, `Online`) | `VARCHAR(50) NOT NULL` | Commercial distribution channel |
| `Customer_Segment`| String (`Consumer`, `Corporate`, `Small Business`) | `VARCHAR(50) NOT NULL` | Purchasing customer demographic |
| `Quantity` | Numeric integer (1 to 9) | `INT NOT NULL` | Quantity of units purchased in the order |
| `Revenue` | Decimal number | `DECIMAL(12,2) NOT NULL` | Total transaction gross revenue |
| `Profit` | Decimal number | `DECIMAL(12,2) NOT NULL` | Total transaction net profit |

> [!NOTE]
> **Data Integrity Observation**: The dataset represents **100,000 distinct orders** for **1,351 unique products**. Multiple rows with the same product name represent legitimate recurring sales over time, not accidental duplicates.

---

## 4. Software & System Requirements

- **Database Engine**: MySQL Community Server 8.0.28+ (MySQL 8.0 CE)
- **Client IDE**: MySQL Workbench 8.0 CE
- **OS**: Windows 10/11, macOS, or Linux
- **Workbench Setting**: Disable Safe Updates (`SET SQL_SAFE_UPDATES = 0;`)

---

## 5. Database Architecture & Schema Design

```
                     +---------------------------------------+
                     |         dim_product                   |
                     +---------------------------------------+
                     | PK  product_id INT                    |
                     |     product_name VARCHAR(500)         |
                     | FK  category_id INT                   |
                     |     actual_price DECIMAL(10,2)        |
                     +-------------------+-------------------+
                                         |
                                         | 1:N
                                         v
+------------------+         +-------------------------------+         +------------------+
|   dim_category   |         |          fact_sales           |         |    dim_region    |
+------------------+         +-------------------------------+         +------------------+
| PK category_id   |<---1:N--| PK fact_sale_id INT           |--1:N--->| PK region_id     |
|    category_name |         | FK product_id INT             |         |    region_name   |
|    main_dept     |         | FK category_id INT            |         +------------------+
+------------------+         | FK region_id INT              |
                             | FK channel_id INT             |         +------------------+
                             | FK segment_id INT             |--1:N--->|   dim_segment    |
                             |    quantity INT               |         +------------------+
                             |    revenue DECIMAL(12,2)      |         | PK segment_id    |
                             |    profit DECIMAL(12,2)       |         |    segment_name  |
                             +---------------+---------------+         +------------------+
                                             |
                                             | 1:N
                                             v
                             +-------------------------------+
                             |          dim_channel          |
                             +-------------------------------+
                             | PK channel_id INT             |
                             |    channel_name VARCHAR(50)   |
                             |    channel_type VARCHAR(50)   |
                             +-------------------------------+
```

---

## 6. Project Structure

```
amazon-sales-mysql-project/
│
├── README.md
├── dataset/
│   └── amazon_big_analyst_dataset.csv
│
├── sql/
│   ├── 01_database_and_tables.sql
│   ├── 02_data_import_and_cleaning.sql
│   ├── 03_basic_sql.sql
│   ├── 04_aggregate_functions.sql
│   ├── 05_subqueries.sql
│   ├── 06_joins.sql
│   ├── 07_window_functions.sql
│   ├── 08_cte_and_case.sql
│   ├── 09_views_and_indexes.sql
│   ├── 10_stored_procedures_and_functions.sql
│   ├── 11_transactions.sql
│   ├── 12_data_validation.sql
│   ├── 13_business_analysis.sql
│   └── 14_drop_delete_truncate_practice.sql
│
└── documentation/
    ├── SQL_Topics_Explained.md
    ├── Business_Questions.md
    └── MySQL_Workbench_Setup.md
```

---

## 7. Execution Guide: Step-by-Step in MySQL Workbench

Open MySQL Workbench 8.0 CE and execute the SQL files in the numbered sequence:

1. **`01_database_and_tables.sql`**: Creates `amazon_sales_project` database, staging table `staging_amazon_sales`, analytical table `sales_data`, and Star Schema tables (`dim_*`, `fact_sales`).
2. **`02_data_import_and_cleaning.sql`**: Imports and sanitizes raw CSV values into typed, constraint-checked analytical relations.
3. **`03_basic_sql.sql`**: Demonstrates `SELECT`, `WHERE`, `AND`/`OR`/`NOT`, `IN`, `BETWEEN`, `LIKE`, aliases, arithmetic, and basic DDL/DML.
4. **`04_aggregate_functions.sql`**: Calculates core financial KPIs, multi-dimensional `GROUP BY` rollups, and group filtering with `HAVING`.
5. **`05_subqueries.sql`**: Single-row, multi-row (`IN`, `ANY`, `ALL`), correlated, scalar, and derived table subqueries.
6. **`06_joins.sql`**: Evaluates `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN`, `CROSS JOIN`, and `SELF JOIN` on Star Schema tables.
7. **`07_window_functions.sql`**: Practical analytics using `ROW_NUMBER`, `RANK`, `DENSE_RANK`, `LEAD`, `LAG`, `FIRST_VALUE`, `LAST_VALUE`, `NTILE(4)`, and custom frame clauses.
8. **`08_cte_and_case.sql`**: Multi-CTE chaining, recursive sequence CTEs, `CASE WHEN`, `IF()`, `IFNULL()`, `COALESCE()`, and string/numeric functions.
9. **`09_views_and_indexes.sql`**: Deploys 5 enterprise views, builds B-Tree composite indexes, and analyzes performance with `EXPLAIN FORMAT=TREE`.
10. **`10_stored_procedures_and_functions.sql`**: Implements deterministic UDF functions and parameterized stored procedures with `IN`/`OUT` parameters.
11. **`11_transactions.sql`**: Tests ACID properties, `COMMIT`, `ROLLBACK`, and `SAVEPOINT` on isolated transaction tables.
12. **`12_data_validation.sql`**: Production audit suite checking NULL counts, boundary conditions, financial anomalies, and foreign key integrity.
13. **`13_business_analysis.sql`**: Answers 35 strategic management questions across revenue, margin, discounting, and ranking.
14. **`14_drop_delete_truncate_practice.sql`**: Practical lab demonstrating the behavioral and architectural differences between `DELETE`, `TRUNCATE`, and `DROP`.

---

## 8. Key Empirical Business Findings

From executing the analytical suite against the 100,000 Amazon sales transactions:

- **Total Enterprise Gross Revenue**: **₹1,084,245,311.75** (~₹1.08 Billion)
- **Total Enterprise Net Profit**: **₹216,504,581.59** (~₹216.50 Million)
- **Overall Operating Profit Margin**: **19.97%**
- **Total Units Sold**: **500,642 units**
- **Catalog Breadth**: **1,351 unique products** across **211 distinct category paths**
- **Customer Sentiment**: Average rating of **4.10 / 5.0**, with top products reaching over 74,000 customer reviews.
- **Geographic Balance**: Revenue is evenly distributed across all 4 regions:
  - North: ₹271.8M (25.07%)
  - West: ₹271.4M (25.03%)
  - South: ₹270.7M (24.97%)
  - East: ₹270.3M (24.93%)
- **Channel Parity**: Online Direct, Marketplace, and Offline channels all maintain healthy margins between 19.9% and 20.0%, proving that omnichannel presence does not cannibalize net profitability.

---

## 9. Interview Preparation: How to Present This Project

When discussing this project in a Data Analyst or Analytics Engineer interview, frame your contribution using the **STAR methodology**:

- **Situation**: "The business had an unstandardized Amazon sales dataset of 100,000 transactions with dirty currency symbols, corrupted ratings, comma-formatted counts, and a legacy flat SQL script that lacked primary keys, indexing, and advanced analytics."
- **Task**: "I was tasked with architecting a robust MySQL 8.0 analytics database, cleaning the ingestion pipeline without losing valid duplicate orders, building a Star Schema, and delivering actionable business insights."
- **Action**: 
  - Designed a two-tier ingestion pattern with raw staging and typed analytical tables.
  - Implemented B-Tree composite indexes to optimize analytical queries.
  - Utilized MySQL 8.0 Window Functions (`DENSE_RANK`, `LAG`, `NTILE`) and CTEs to segment products into revenue tiers and evaluate rank drop-offs.
  - Built parameterized stored procedures and deterministic UDFs for automated KPI reporting.
- **Result**: "Delivered an enterprise-grade SQL codebase with 35 strategic business queries answering key questions on a ₹1.08 Billion portfolio, identifying that top electronics account for over 45% of revenue and demonstrating that high discounts on low-cost accessories preserve 20%+ operating margins."

---

## 10. License & Author Attribution

- **Project Author**: Prepared for Enterprise Data Analyst Portfolio
- **Database Engine**: MySQL Community Server 8.0 CE
- **License**: MIT Open Source License
