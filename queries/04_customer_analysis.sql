-- ============================================================
# SQL Sales Analysis — 04 Customer Analysis
# ============================================================

-- Customer Segment Analysis
SELECT
    c.segment,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value,
    ROUND(AVG(SUM(oi.sales)) OVER (PARTITION BY c.segment)::numeric, 2) AS avg_sales_per_customer
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed'
GROUP BY c.segment
ORDER BY total_sales DESC;

-- Customer Lifetime Value (CLV) by Segment
WITH customer_ltv AS (
    SELECT
        c.customer_id,
        c.segment,
        c.customer_since,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.sales)::numeric, 2) AS lifetime_sales,
        ROUND(SUM(oi.profit)::numeric, 2) AS lifetime_profit,
        MAX(o.order_date) AS last_order_date,
        ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY c.customer_id, c.segment, c.customer_since
)
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(lifetime_sales)::numeric, 2) AS avg_ltv,
    ROUND(SUM(lifetime_sales)::numeric, 2) AS total_segment_ltv,
    ROUND(AVG(total_orders)::numeric, 2) AS avg_orders_per_customer,
    ROUND(AVG(lifetime_profit)::numeric, 2) AS avg_customer_profit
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
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    MAX(o.order_date) AS last_order_date
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON c.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.segment, r.region_name
ORDER BY total_sales DESC
LIMIT 10;

-- Customers with No Orders in Last 90 Days (At-Risk)
WITH last_order AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.email,
        c.segment,
        MAX(o.order_date) AS last_order_date,
        (SELECT MAX(order_date) FROM orders) AS max_order_date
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
ORDER BY days_since_last_order DESC;

-- ============================================================
-- End of Customer Analysis
-- ============================================================
