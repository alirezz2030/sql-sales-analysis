-- ============================================================
-- Shipping Analysis: ship mode performance and shipping days
-- Shipping days = ship_date - order_date (calendar days).
-- ============================================================

-- Shipping Mode Performance (order-level metrics)
WITH order_level AS (
    SELECT
        o.order_id,
        o.ship_mode,
        (o.ship_date - o.order_date) AS shipping_days,
        SUM(oi.sales) AS order_sales,
        SUM(oi.profit) AS order_profit
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.order_id, o.ship_mode, o.ship_date, o.order_date
)
SELECT
    ship_mode,
    COUNT(*) AS total_orders,
    ROUND(SUM(order_sales), 2) AS total_sales,
    ROUND(SUM(order_profit), 2) AS total_profit,
    ROUND(AVG(shipping_days), 2) AS avg_shipping_days,
    ROUND(AVG(order_sales), 2) AS avg_order_value
FROM order_level
GROUP BY ship_mode
ORDER BY total_sales DESC;

-- Orders by Ship Mode and Status (distinct orders, all statuses)
SELECT
    o.ship_mode,
    o.order_status,
    COUNT(DISTINCT o.order_id) AS order_count,
    ROUND(COALESCE(SUM(oi.sales), 0), 2) AS gross_item_value
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.ship_mode, o.order_status
ORDER BY o.ship_mode, order_count DESC, o.order_status;

-- Shipping Delay Analysis: Completed orders shipped more than 3 days after order
WITH order_totals AS (
    SELECT order_id, SUM(sales) AS order_sales
    FROM order_items
    GROUP BY order_id
)
SELECT
    o.order_id,
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    o.order_date,
    o.ship_date,
    (o.ship_date - o.order_date) AS shipping_days,
    o.ship_mode,
    ROUND(COALESCE(ot.order_sales, 0), 2) AS order_sales
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN order_totals ot ON o.order_id = ot.order_id
WHERE o.order_status = 'Completed'
  AND (o.ship_date - o.order_date) > 3
ORDER BY shipping_days DESC, order_sales DESC, o.order_id
LIMIT 20;

-- Average Shipping Days by Mode (Completed orders)
SELECT
    ship_mode,
    ROUND(AVG(ship_date - order_date), 2) AS avg_shipping_days,
    MIN(ship_date - order_date) AS min_shipping_days,
    MAX(ship_date - order_date) AS max_shipping_days,
    COUNT(*) AS total_orders
FROM orders
WHERE order_status = 'Completed'
GROUP BY ship_mode
ORDER BY avg_shipping_days, ship_mode;

-- ============================================================
-- End of Shipping Analysis
-- ============================================================
