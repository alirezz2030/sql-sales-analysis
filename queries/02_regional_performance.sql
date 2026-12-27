-- ============================================================
-- Regional Performance: sales and profit by region
-- Completed orders only; revenue is SUM(order_items.sales).
-- ============================================================

-- Sales and Profit by Region
SELECT
    r.region_name,
    r.country,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    ROUND(SUM(oi.sales), 2) AS total_sales,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    ROUND(SUM(oi.sales) / NULLIF(COUNT(DISTINCT o.order_id), 0), 2) AS avg_order_value,
    ROUND(SUM(oi.profit) / NULLIF(SUM(oi.sales), 0) * 100, 2) AS profit_margin_pct
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON o.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY r.region_id, r.region_name, r.country
ORDER BY total_sales DESC;

-- Regions Ranked by Sales and Profit (window functions)
SELECT
    r.region_name,
    r.country,
    ROUND(SUM(oi.sales), 2) AS total_sales,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    RANK() OVER (ORDER BY SUM(oi.sales) DESC) AS sales_rank,
    DENSE_RANK() OVER (ORDER BY SUM(oi.profit) DESC) AS profit_rank,
    NTILE(4) OVER (ORDER BY SUM(oi.sales) DESC) AS sales_quartile
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN regions r ON o.region_id = r.region_id
WHERE o.order_status = 'Completed'
GROUP BY r.region_id, r.region_name, r.country
ORDER BY sales_rank, r.region_name;

-- Monthly Sales by Region (last 6 months present in the data)
WITH bounds AS (
    SELECT DATE_TRUNC('month', MAX(order_date)) - INTERVAL '5 months' AS start_month
    FROM orders
    WHERE order_status = 'Completed'
),
regional_monthly AS (
    SELECT
        r.region_name,
        DATE_TRUNC('month', o.order_date)::date AS order_month,
        ROUND(SUM(oi.sales), 2) AS monthly_sales
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN regions r ON o.region_id = r.region_id
    WHERE o.order_status = 'Completed'
      AND o.order_date >= (SELECT start_month FROM bounds)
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
