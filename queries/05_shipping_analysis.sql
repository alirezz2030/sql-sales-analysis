-- ============================================================
# SQL Sales Analysis — 05 Shipping Analysis
# ============================================================

-- Shipping Mode Performance
SELECT
    o.ship_mode,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    ROUND(AVG(o.ship_date - o.order_date)::numeric, 2) AS avg_shipping_days,
    ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed'
GROUP BY o.ship_mode
ORDER BY total_sales DESC;

-- Orders by Ship Mode and Status
SELECT
    o.ship_mode,
    o.order_status,
    COUNT(*) AS order_count,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.ship_mode, o.order_status
ORDER BY o.ship_mode, order_count DESC;

-- Shipping Delay Analysis (Orders where ship_date > order_date + 3 days)
SELECT
    o.order_id,
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    o.order_date,
    o.ship_date,
    (o.ship_date - o.order_date) AS shipping_days,
    o.ship_mode,
    ROUND(oi.sales::numeric, 2) AS order_sales
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed'
  AND (o.ship_date - o.order_date) > 3
ORDER BY shipping_days DESC, order_sales DESC
LIMIT 20;

-- Average Shipping Days by Mode
SELECT
    o.ship_mode,
    ROUND(AVG(o.ship_date - o.order_date)::numeric, 2) AS avg_shipping_days,
    MIN(o.ship_date - o.order_date) AS min_shipping_days,
    MAX(o.ship_date - o.order_date) AS max_shipping_days,
    COUNT(*) AS total_orders
FROM orders o
WHERE o.order_status = 'Completed'
GROUP BY o.ship_mode
ORDER BY avg_shipping_days;

-- ============================================================
-- End of Shipping Analysis
-- ============================================================
