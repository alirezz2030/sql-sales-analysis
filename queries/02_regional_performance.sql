-- ============================================================
# SQL Sales Analysis — 02 Regional Performance
# ============================================================

-- Sales and Profit by Region
SELECT
    r.region_name,
    r.country,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    ROUND(AVG(oi.sales)::numeric, 2) AS avg_order_value,
    ROUND((SUM(oi.profit) / NULLIF(SUM(oi.sales), 0)) * 100, 2) AS profit_margin_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON o.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY r.region_id, r.region_name, r.country
ORDER BY total_sales DESC;

-- Top Regions by Sales with Rank
SELECT
    r.region_name,
    r.country,
    ROUND(SUM(oi.sales)::numeric, 2) AS total_sales,
    ROUND(SUM(oi.profit)::numeric, 2) AS total_profit,
    RANK() OVER (ORDER BY SUM(oi.sales) DESC) AS sales_rank,
    DENSE_RANK() OVER (ORDER BY SUM(oi.profit) DESC) AS profit_rank,
    NTILE(4) OVER (ORDER BY SUM(oi.sales) DESC) AS sales_quartile
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON o.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY r.region_id, r.region_name, r.country
ORDER BY sales_rank;

-- Monthly Sales by Region (Trend)
WITH regional_monthly AS (
    SELECT
        r.region_name,
        DATE_TRUNC('month', o.order_date) AS order_month,
        ROUND(SUM(oi.sales)::numeric, 2) AS monthly_sales
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN regions r ON o.region_id = r.region_id
    WHERE o.order_status = 'Completed'
      AND o.order_date >= (SELECT MAX(order_date) FROM orders) - INTERVAL '6 months'
    GROUP BY r.region_name, DATE_TRUNC('month', o.order_date)
)
SELECT
    region_name,
    TO_CHAR(order_month, 'YYYY-MM') AS month,
    monthly_sales
FROM regional_monthly
ORDER BY region_name, order_month;

-- ============================================================
-- End of Regional Performance
-- ============================================================
