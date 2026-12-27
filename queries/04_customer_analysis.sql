-- ============================================================
-- Customer Analysis: segment totals, AOV and sales per customer
-- All metrics use Completed orders only. "At-risk" means no
-- Completed order for more than 90 days before the most recent
-- Completed order in the dataset (customers with zero Completed
-- orders are not listed).
-- ============================================================

-- Customer Segment Analysis (customer-level aggregation first)
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.segment,
        COUNT(DISTINCT o.order_id) AS orders,
        SUM(oi.sales) AS sales,
        SUM(oi.profit) AS profit
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, c.segment
)
SELECT
    segment,
    COUNT(*) AS total_customers,
    SUM(orders) AS total_orders,
    ROUND(SUM(sales), 2) AS total_sales,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(SUM(sales) / NULLIF(SUM(orders), 0), 2) AS avg_order_value,
    ROUND(AVG(sales), 2) AS avg_sales_per_customer
FROM customer_sales
GROUP BY segment
ORDER BY total_sales DESC;

-- Customer Lifetime Value (CLV) by Segment
WITH order_values AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        SUM(oi.sales) AS order_sales,
        SUM(oi.profit) AS order_profit
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.order_id, o.customer_id, o.order_date
),
customer_ltv AS (
    SELECT
        c.customer_id,
        c.segment,
        COUNT(ov.order_id) AS total_orders,
        SUM(ov.order_sales) AS lifetime_sales,
        SUM(ov.order_profit) AS lifetime_profit,
        MAX(ov.order_date) AS last_order_date,
        AVG(ov.order_sales) AS avg_order_value
    FROM customers c
    JOIN order_values ov ON c.customer_id = ov.customer_id
    GROUP BY c.customer_id, c.segment
)
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(lifetime_sales), 2) AS avg_ltv,
    ROUND(SUM(lifetime_sales), 2) AS total_segment_ltv,
    ROUND(AVG(total_orders), 2) AS avg_orders_per_customer,
    ROUND(AVG(lifetime_profit), 2) AS avg_customer_profit
FROM customer_ltv
GROUP BY segment
ORDER BY total_segment_ltv DESC;

-- Top Customers by Sales
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email,
    c.segment,
    r.region_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.sales), 2) AS total_sales,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    MAX(o.order_date) AS last_order_date
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON c.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.segment, r.region_name
ORDER BY total_sales DESC, c.customer_id
LIMIT 10;

-- At-Risk Customers: last Completed order more than 90 days before
-- the most recent Completed order in the dataset
WITH last_order AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.email,
        c.segment,
        MAX(o.order_date) AS last_order_date,
        (SELECT MAX(order_date) FROM orders WHERE order_status = 'Completed') AS max_order_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.segment
)
SELECT
    customer_id,
    customer_name,
    email,
    segment,
    last_order_date,
    (max_order_date - last_order_date) AS days_since_last_order
FROM last_order
WHERE (max_order_date - last_order_date) > 90
ORDER BY days_since_last_order DESC, customer_id;

-- ============================================================
-- End of Customer Analysis
-- ============================================================
