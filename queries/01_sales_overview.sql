-- ============================================================
# SQL Sales Analysis — 01 Sales Overview (KPIs)
# ============================================================

-- Total Sales, Profit, Orders, and Customers
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS total_customers,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value,
    ROUND((SUM(oi.profit) / NULLIF(SUM(oi.sales), 0)) * 100, 2) AS profit_margin_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed';

-- Monthly Sales Trend (Last 12 Months)
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date) AS order_month,
        ROUND(SUM(oi.sales)::numeric, 2) AS monthly_sales,
        ROUND(SUM(oi.profit)::numeric, 2) AS monthly_profit,
        COUNT(DISTINCT o.order_id) AS monthly_orders
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
      AND o.order_date >= (SELECT MAX(order_date) FROM orders) - INTERVAL '12 months'
    GROUP BY 1
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    monthly_sales,
    monthly_profit,
    monthly_orders,
    ROUND((monthly_sales - LAG(monthly_sales) OVER (ORDER BY order_month)) / NULLIF(LAG(monthly_sales) OVER (ORDER BY order_month), 0) * 100, 2) AS mom_growth_pct
FROM monthly_sales
ORDER BY order_month;

-- Sales by Ship Mode
SELECT
    o.ship_mode,
    COUNT(DISTINCT o.order_id) AS orders,
    ROUND(SUM(oi.sales)::numeric, 2) AS sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS profit,
    ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed'
GROUP BY o.ship_mode
ORDER BY sales DESC;

-- ============================================================
-- End of Sales Overview
-- ============================================================
