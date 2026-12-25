-- ============================================================
# SQL Sales Analysis — 06 Advanced Queries (Window Functions & CTEs)
# ============================================================

-- Running Total Sales by Month
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS order_month,
        ROUND(SUM(oi.sales)::numeric, 2) AS monthly_sales
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY 1
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    monthly_sales,
    ROUND(SUM(monthly_sales) OVER (ORDER BY order_month ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)::numeric, 2) AS running_total_sales
FROM monthly_sales
ORDER BY order_month;

-- 3-Month Moving Average of Sales
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS order_month,
        ROUND(SUM(oi.sales)::numeric, 2) AS monthly_sales
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY 1
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    monthly_sales,
    ROUND(AVG(monthly_sales) OVER (ORDER BY order_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)::numeric, 2) AS moving_avg_3m_sales
FROM monthly_sales
ORDER BY order_month;

-- Rank Products Within Each Category by Sales
WITH product_sales AS (
    SELECT
        p.category,
        p.product_name,
        ROUND(SUM(oi.sales)::numeric, 2) AS product_sales,
        ROUND(SUM(oi.profit)::numeric, 2) AS product_profit
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    WHERE o.order_status = 'Completed'
    GROUP BY p.category, p.product_name
)
SELECT
    category,
    product_name,
    product_sales,
    product_profit,
    RANK() OVER (PARTITION BY category ORDER BY product_sales DESC) AS category_sales_rank
FROM product_sales
ORDER BY category, category_sales_rank;

-- Customer Cohort Analysis (First Order Month)
WITH customer_first_order AS (
    SELECT
        c.customer_id,
        DATE_TRUNC('month', MIN(o.order_date)) AS cohort_month
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id
),
order_cohort AS (
    SELECT
        o.customer_id,
        DATE_TRUNC('month', o.order_date) AS order_month,
        cfo.cohort_month,
        EXTRACT(MONTH FROM AGE(DATE_TRUNC('month', o.order_date), cfo.cohort_month)) AS cohort_period
    FROM orders o
    JOIN customer_first_order cfo ON o.customer_id = cfo.customer_id
    WHERE o.order_status = 'Completed'
)
SELECT
    cohort_month,
    cohort_period,
    COUNT(DISTINCT customer_id) AS retained_customers
FROM order_cohort
GROUP BY cohort_month, cohort_period
ORDER BY cohort_month, cohort_period;

-- Profitability by Order Size (Small vs Medium vs Large Orders)
WITH order_values AS (
    SELECT
        o.order_id,
        SUM(oi.sales) AS order_sales,
        CASE
            WHEN SUM(oi.sales) < 100 THEN 'Small (< $100)'
            WHEN SUM(oi.sales) < 500 THEN 'Medium ($100-$500)'
            ELSE 'Large (> $500)'
        END AS order_size_bucket
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.order_id
)
SELECT
    order_size_bucket,
    COUNT(*) AS order_count,
    ROUND(AVG(order_sales)::numeric, 2) AS avg_order_value,
    ROUND(SUM(order_sales)::numeric, 2) AS total_sales
FROM order_values
GROUP BY order_size_bucket
ORDER BY 
    CASE order_size_bucket
        WHEN 'Small (< $100)' THEN 1
        WHEN 'Medium ($100-$500)' THEN 2
        ELSE 3
    END;

-- ============================================================
-- End of Advanced Queries
-- ============================================================
