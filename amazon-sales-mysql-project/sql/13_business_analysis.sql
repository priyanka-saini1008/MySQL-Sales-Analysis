-- =====================================================================================
-- SCRIPT 13: COMPREHENSIVE BUSINESS ANALYSIS (35 STRATEGIC QUESTIONS)
-- PROJECT: AMAZON SALES ANALYSIS (MYSQL 8.0 CE)
-- DATABASE: amazon_sales_project
-- PURPOSE:
--   Executive and managerial analytics answering 35 real-world e-commerce business questions
--   using advanced SQL techniques: Aggregations, Joins, Subqueries, CTEs, and Window Functions.
-- =====================================================================================

USE amazon_sales_project;

-- =====================================================================================
-- SECTION 1: CORE REVENUE & PROFITABILITY DRIVERS (Q1 - Q6)
-- =====================================================================================

-- Question 1: Which are the top 10 products by total revenue?
-- Strategic Insight: Identifies the catalog's anchor revenue generators for inventory priority.
SELECT 
    product_name,
    category,
    SUM(quantity) AS units_sold,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit
FROM sales_data
GROUP BY product_name, category
ORDER BY total_revenue DESC
LIMIT 10;

-- Question 2: Which products generate the highest profit?
-- Strategic Insight: Highlights true bottom-line drivers vs revenue vanity metrics.
SELECT 
    product_name,
    category,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY product_name, category
ORDER BY total_profit DESC
LIMIT 10;

-- Question 3: Which category generates the most revenue?
-- Strategic Insight: Informs category management budget allocation and supplier negotiations.
SELECT 
    category,
    COUNT(*) AS total_orders,
    SUM(quantity) AS units_sold,
    ROUND(SUM(revenue), 2) AS category_revenue,
    ROUND((SUM(revenue) / (SELECT SUM(revenue) FROM sales_data)) * 100, 2) AS revenue_share_pct
FROM sales_data
GROUP BY category
ORDER BY category_revenue DESC
LIMIT 10;

-- Question 4: Which region generates the highest profit?
-- Strategic Insight: Directs regional marketing expenditure and logistical fulfillment hubs.
SELECT 
    region,
    COUNT(*) AS transaction_volume,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY region
ORDER BY total_profit DESC;

-- Question 5: Which sales channel performs better in revenue and profitability?
-- Strategic Insight: Evaluates direct vs platform commission channel efficiency.
SELECT 
    sales_channel,
    COUNT(*) AS total_orders,
    ROUND(SUM(revenue), 2) AS channel_revenue,
    ROUND(SUM(profit), 2) AS channel_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS channel_margin_pct
FROM sales_data
GROUP BY sales_channel
ORDER BY channel_revenue DESC;

-- Question 6: Which customer segment contributes the most revenue and margin?
-- Strategic Insight: Profiles B2B corporate vs small business vs consumer purchasing power.
SELECT 
    customer_segment,
    COUNT(*) AS order_count,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(AVG(revenue), 2) AS avg_order_value,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS segment_margin_pct
FROM sales_data
GROUP BY customer_segment
ORDER BY total_revenue DESC;

-- =====================================================================================
-- SECTION 2: PRICING, DISCOUNTING & CUSTOMER SENTIMENT (Q7 - Q10)
-- =====================================================================================

-- Question 7: Which products have discounts above 50% and what is their profitability?
SELECT 
    product_name,
    category,
    actual_price,
    discount,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS realized_margin_pct
FROM sales_data
WHERE discount > 50.00
GROUP BY product_name, category, actual_price, discount
ORDER BY discount DESC, total_revenue DESC
LIMIT 15;

-- Question 8: Which products maintain elite ratings above 4.0 with substantial review volume?
SELECT 
    product_name,
    category,
    actual_price,
    ROUND(AVG(rating), 2) AS avg_rating,
    MAX(rating_count) AS total_reviews,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM sales_data
WHERE rating > 4.0
GROUP BY product_name, category, actual_price
HAVING MAX(rating_count) >= 5000
ORDER BY avg_rating DESC, total_reviews DESC
LIMIT 15;

-- Question 9: Which products have the highest rating counts (most popular products)?
SELECT 
    product_name,
    category,
    actual_price,
    rating,
    rating_count
FROM sales_data
WHERE rating_count IS NOT NULL
GROUP BY product_name, category, actual_price, rating, rating_count
ORDER BY rating_count DESC
LIMIT 10;

-- Question 10: Which products or orders have negative profit?
-- Audit finding: Confirms 0 transactions operate at a loss.
SELECT 
    sale_id,
    product_name,
    revenue,
    profit
FROM sales_data
WHERE profit < 0;

-- =====================================================================================
-- SECTION 3: BENCHMARK & COMPARATIVE ANALYTICS (Q11 - Q15)
-- =====================================================================================

-- Question 11: Which products have revenue above the overall average product revenue?
WITH product_level_revenue AS (
    SELECT 
        product_name,
        category,
        ROUND(SUM(revenue), 2) AS total_product_revenue
    FROM sales_data
    GROUP BY product_name, category
)
SELECT 
    product_name,
    category,
    total_product_revenue,
    (SELECT ROUND(AVG(total_product_revenue), 2) FROM product_level_revenue) AS enterprise_avg_product_rev,
    ROUND(total_product_revenue - (SELECT AVG(total_product_revenue) FROM product_level_revenue), 2) AS revenue_surplus
FROM product_level_revenue
WHERE total_product_revenue > (SELECT AVG(total_product_revenue) FROM product_level_revenue)
ORDER BY total_product_revenue DESC
LIMIT 15;

-- Question 12: Which category has the highest average discount offered to customers?
SELECT 
    category,
    COUNT(*) AS total_sales,
    ROUND(AVG(discount), 2) AS avg_discount_offered_pct,
    ROUND(MAX(discount), 2) AS peak_discount_offered_pct
FROM sales_data
GROUP BY category
ORDER BY avg_discount_offered_pct DESC
LIMIT 10;

-- Question 13: Which products have the lowest profit margin percentage?
SELECT 
    product_name,
    category,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct
FROM sales_data
GROUP BY product_name, category
HAVING SUM(revenue) > 100000
ORDER BY profit_margin_pct ASC
LIMIT 15;

-- Question 14: Which geographic region recorded the highest quantity of units sold?
SELECT 
    region,
    SUM(quantity) AS total_units_sold,
    COUNT(*) AS total_orders,
    ROUND(SUM(revenue), 2) AS regional_revenue
FROM sales_data
GROUP BY region
ORDER BY total_units_sold DESC;

-- Question 15: Which products have missing or unrated reviews?
SELECT 
    product_name,
    category,
    actual_price,
    COUNT(*) AS orders_without_rating
FROM sales_data
WHERE rating IS NULL
GROUP BY product_name, category, actual_price
ORDER BY orders_without_rating DESC
LIMIT 10;

-- =====================================================================================
-- SECTION 4: HIERARCHY, RANKING & WINDOW ANALYTICS (Q16 - Q20)
-- =====================================================================================

-- Question 16: Which categories contain the highest number of distinct products?
SELECT 
    category,
    COUNT(DISTINCT product_name) AS distinct_product_count,
    COUNT(*) AS total_orders
FROM sales_data
GROUP BY category
ORDER BY distinct_product_count DESC
LIMIT 10;

-- Question 17: Which products hold the #1 highest revenue rank within each category?
WITH ranked_products_per_cat AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS total_revenue,
        ROW_NUMBER() OVER (
            PARTITION BY category 
            ORDER BY SUM(revenue) DESC
        ) AS rank_in_cat
    FROM sales_data
    GROUP BY category, product_name
)
SELECT 
    category,
    product_name AS champion_product,
    total_revenue
FROM ranked_products_per_cat
WHERE rank_in_cat = 1
ORDER BY total_revenue DESC
LIMIT 15;

-- Question 18: Which products generate revenue strictly above their OWN category's average product revenue?
WITH product_summary AS (
    SELECT 
        category,
        product_name,
        ROUND(SUM(revenue), 2) AS product_revenue
    FROM sales_data
    GROUP BY category, product_name
),
category_benchmarks AS (
    SELECT 
        category,
        ROUND(AVG(product_revenue), 2) AS cat_avg_product_rev
    FROM product_summary
    GROUP BY category
)
SELECT 
    p.category,
    p.product_name,
    p.product_revenue,
    cb.cat_avg_product_rev,
    ROUND(p.product_revenue - cb.cat_avg_product_rev, 2) AS revenue_above_category_mean
FROM product_summary p
JOIN category_benchmarks cb ON p.category = cb.category
WHERE p.product_revenue > cb.cat_avg_product_rev
ORDER BY revenue_above_category_mean DESC
LIMIT 20;

-- Question 19: Which products belong to the top 25% revenue quartile (Tier 1 / Platinum)?
WITH product_tiers AS (
    SELECT 
        product_name,
        category,
        ROUND(SUM(revenue), 2) AS total_revenue,
        NTILE(4) OVER (ORDER BY SUM(revenue) DESC) AS revenue_quartile
    FROM sales_data
    GROUP BY product_name, category
)
SELECT 
    product_name,
    category,
    total_revenue,
    revenue_quartile
FROM product_tiers
WHERE revenue_quartile = 1
ORDER BY total_revenue DESC
LIMIT 15;

-- Question 20: Which regions achieve profit strictly above the average regional profit?
WITH regional_profit AS (
    SELECT 
        region,
        ROUND(SUM(profit), 2) AS total_profit
    FROM sales_data
    GROUP BY region
)
SELECT 
    region,
    total_profit,
    ROUND((SELECT AVG(total_profit) FROM regional_profit), 2) AS benchmark_regional_avg_profit,
    ROUND(total_profit - (SELECT AVG(total_profit) FROM regional_profit), 2) AS profit_surplus
FROM regional_profit
WHERE total_profit > (SELECT AVG(total_profit) FROM regional_profit)
ORDER BY total_profit DESC;

-- =====================================================================================
-- SECTION 5: ADVANCED STRATEGIC & MULTI-DIMENSIONAL QUESTIONS (Q21 - Q35)
-- =====================================================================================

-- Question 21: Cross-channel margin comparison: Does Online or Marketplace yield higher profit margin?
SELECT 
    sales_channel,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS profit_margin_pct,
    ROUND(AVG(revenue), 2) AS avg_order_ticket_size
FROM sales_data
GROUP BY sales_channel
ORDER BY profit_margin_pct DESC;

-- Question 22: What is the optimal discount sweet spot for maximizing profit?
SELECT 
    CASE 
        WHEN discount = 0 THEN '0% No Discount'
        WHEN discount <= 15 THEN '1% - 15% Low'
        WHEN discount <= 35 THEN '16% - 35% Moderate'
        WHEN discount <= 60 THEN '36% - 60% High'
        ELSE 'Over 60% Clearance'
    END AS discount_range,
    COUNT(*) AS total_orders,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS realized_margin_pct
FROM sales_data
GROUP BY discount_range
ORDER BY total_profit DESC;

-- Question 23: Which customer segment generates the largest basket size (Units per Order)?
SELECT 
    customer_segment,
    COUNT(*) AS order_count,
    SUM(quantity) AS total_units_purchased,
    ROUND(AVG(quantity), 2) AS avg_units_per_order,
    ROUND(AVG(revenue), 2) AS avg_revenue_per_order
FROM sales_data
GROUP BY customer_segment
ORDER BY avg_units_per_order DESC;

-- Question 24: Top 3 most profitable products in each geographic region (Window Function Rank)
WITH ranked_regional_products AS (
    SELECT 
        region,
        product_name,
        ROUND(SUM(profit), 2) AS total_profit,
        DENSE_RANK() OVER (
            PARTITION BY region 
            ORDER BY SUM(profit) DESC
        ) AS profit_rank
    FROM sales_data
    GROUP BY region, product_name
)
SELECT 
    region,
    profit_rank,
    product_name,
    total_profit
FROM ranked_regional_products
WHERE profit_rank <= 3
ORDER BY region, profit_rank;

-- Question 25: What is the revenue gap between consecutive top 5 products (Using LAG)?
WITH top5_products AS (
    SELECT 
        product_name,
        ROUND(SUM(revenue), 2) AS total_revenue
    FROM sales_data
    GROUP BY product_name
    ORDER BY total_revenue DESC
    LIMIT 5
)
SELECT 
    product_name,
    total_revenue,
    LAG(total_revenue, 1) OVER (ORDER BY total_revenue DESC) AS predecessor_revenue,
    ROUND(LAG(total_revenue, 1) OVER (ORDER BY total_revenue DESC) - total_revenue, 2) AS gap_to_leader
FROM top5_products;

-- Question 26: Cumulative running revenue across the top 10 best-selling products
WITH top10_catalog AS (
    SELECT 
        product_name,
        ROUND(SUM(revenue), 2) AS revenue
    FROM sales_data
    GROUP BY product_name
    ORDER BY revenue DESC
    LIMIT 10
)
SELECT 
    ROW_NUMBER() OVER (ORDER BY revenue DESC) AS leaderboard_position,
    product_name,
    revenue,
    SUM(revenue) OVER (
        ORDER BY revenue DESC 
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_running_revenue
FROM top10_catalog;

-- Question 27: Star Schema Join: Channel & Segment Revenue Contribution Breakdown
SELECT 
    ch.channel_name,
    seg.segment_name,
    COUNT(f.fact_sale_id) AS total_sales,
    ROUND(SUM(f.revenue), 2) AS gross_revenue,
    ROUND(SUM(f.profit), 2) AS gross_profit,
    ROUND((SUM(f.profit) / SUM(f.revenue)) * 100, 2) AS margin_pct
FROM fact_sales f
JOIN dim_channel ch ON f.channel_id = ch.channel_id
JOIN dim_segment seg ON f.segment_id = seg.segment_id
GROUP BY ch.channel_name, seg.segment_name
ORDER BY ch.channel_name, gross_revenue DESC;

-- Question 28: Detect high-rated products (rating >= 4.5) with low review volume (rating_count < 100)
-- Business Value: Hidden gems needing promotional campaigns to drive review discovery.
SELECT 
    product_name,
    category,
    actual_price,
    rating,
    rating_count,
    ROUND(SUM(revenue), 2) AS recorded_revenue
FROM sales_data
WHERE rating >= 4.5 AND rating_count < 100
GROUP BY product_name, category, actual_price, rating, rating_count
ORDER BY recorded_revenue DESC
LIMIT 15;

-- Question 29: Identify products that exhibit low ratings (rating < 3.0) despite heavy discounts (> 50%)
-- Business Value: Defective or unsatisfactory merchandise needing quality audits.
SELECT 
    product_name,
    category,
    discount,
    rating,
    rating_count,
    COUNT(*) AS return_risk_orders
FROM sales_data
WHERE rating < 3.0 AND discount > 50.00
GROUP BY product_name, category, discount, rating, rating_count
ORDER BY return_risk_orders DESC
LIMIT 15;

-- Question 30: What is the highest and lowest discount offered within each product category?
SELECT 
    category,
    MIN(discount) AS lowest_cat_discount,
    MAX(discount) AS highest_cat_discount,
    ROUND(AVG(discount), 2) AS avg_cat_discount,
    ROUND(MAX(discount) - MIN(discount), 2) AS discount_spread
FROM sales_data
GROUP BY category
ORDER BY discount_spread DESC
LIMIT 15;

-- Question 31: Which products generate over 10,000,000 in revenue but have below-average profit margin?
WITH enterprise_margin AS (
    SELECT (SUM(profit) / SUM(revenue)) * 100 AS benchmark_margin FROM sales_data
)
SELECT 
    product_name,
    category,
    ROUND(SUM(revenue), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND((SUM(profit) / SUM(revenue)) * 100, 2) AS product_margin_pct,
    ROUND((SELECT benchmark_margin FROM enterprise_margin), 2) AS enterprise_benchmark_margin
FROM sales_data
GROUP BY product_name, category
HAVING SUM(revenue) > 10000000 
   AND (SUM(profit) / SUM(revenue)) * 100 < (SELECT benchmark_margin FROM enterprise_margin)
ORDER BY total_revenue DESC
LIMIT 10;

-- Question 32: Category department breakdown using SUBSTRING_INDEX
SELECT 
    SUBSTRING_INDEX(category, '|', 1) AS primary_department,
    COUNT(DISTINCT product_name) AS product_count,
    COUNT(*) AS total_orders,
    ROUND(SUM(revenue), 2) AS department_revenue,
    ROUND(SUM(profit), 2) AS department_profit
FROM sales_data
GROUP BY SUBSTRING_INDEX(category, '|', 1)
ORDER BY department_revenue DESC;

-- Question 33: Regional Market Share Contribution (% of Enterprise Revenue)
SELECT 
    region,
    ROUND(SUM(revenue), 2) AS regional_revenue,
    ROUND((SUM(revenue) / (SELECT SUM(revenue) FROM sales_data)) * 100, 2) AS revenue_market_share_pct
FROM sales_data
GROUP BY region
ORDER BY regional_revenue DESC;

-- Question 34: Find products where the realized revenue per unit significantly exceeds listed price
SELECT 
    product_name,
    actual_price,
    ROUND(AVG(revenue / quantity), 2) AS realized_avg_unit_revenue,
    ROUND(AVG(revenue / quantity) - actual_price, 2) AS price_delta
FROM sales_data
GROUP BY product_name, actual_price
ORDER BY price_delta DESC
LIMIT 10;

-- Question 35: Executive Pareto Distribution: Top 20% products revenue contribution
WITH ranked_catalog AS (
    SELECT 
        product_name,
        SUM(revenue) AS product_revenue,
        NTILE(5) OVER (ORDER BY SUM(revenue) DESC) AS quintile
    FROM sales_data
    GROUP BY product_name
)
SELECT 
    quintile,
    COUNT(*) AS product_count,
    ROUND(SUM(product_revenue), 2) AS quintile_revenue,
    ROUND((SUM(product_revenue) / (SELECT SUM(revenue) FROM sales_data)) * 100, 2) AS revenue_share_pct
FROM ranked_catalog
GROUP BY quintile
ORDER BY quintile ASC;
