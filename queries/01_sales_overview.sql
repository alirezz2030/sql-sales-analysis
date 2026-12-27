-- ============================================================
-- Sales Overview KPIs: orders, customers, sales, profit, AOV and margin
-- Revenue and profit are defined on Completed orders only.
-- ============================================================

-- Total Sales, Profit, Orders, Customers, Average Order Value and Margin
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS total_customers,
    ROUND(SUM(oi.sales), 2) AS total_sales,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    ROUND(SUM(oi.sales) / NULLIF(COUNT(DISTINCT o.order_id), 0), 2) AS avg_order_value,
    ROUND(SUM(oi.profit) / NULLIF(SUM(oi.sales), 0) * 100, 2) AS profit_margin_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status = 'Completed';

-- Monthly Sales Trend (last 12 months present in the data)
WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_date)::date AS order_month,
        ROUND(SUM(oi.sales), 2) AS monthly_sales,
        ROUND(SUM(oi.profit), 2) AS monthly_profit,
        COUNT(DISTINCT o.order_id) AS monthly_orders
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
      AND o.order_date >= (
          SELECT DATE_TRUNC('month', MAX(order_date)) - INTERVAL '11 months'
          FROM orders
          WHERE order_status = 'Completed'
      )
    GROUP BY 1
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    monthly_sales,
    monthly_profit,
    monthly_orders,
    ROUND(
        (monthly_sales - LAG(monthly_sales) OVER (ORDER BY order_month))
        / NULLIF(LAG(monthly_sales) OVER (ORDER BY order_month), 0) * 100,
        2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY order_month;

-- Sales by Ship Mode (order-level averages, not line-item averages)
WITH order_level AS (
    SELECT
        o.order_id,
        o.ship_mode,
        SUM(oi.sales) AS order_sales,
        SUM(oi.profit) AS order_profit
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'Completed'
    GROUP BY o.order_id, o.ship_mode
)
SELECT
    ship_mode,
    COUNT(*) AS orders,
    ROUND(SUM(order_sales), 2) AS sales,
    ROUND(SUM(order_profit), 2) AS profit,
    ROUND(AVG(order_sales), 2) AS avg_order_value
FROM order_level
GROUP BY ship_mode
ORDER BY sales DESC;

-- ============================================================
-- End of Sales Overview
-- ============================================================
