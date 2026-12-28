# SQL Sales Analysis

> **Real-data companion:** For PostgreSQL analytics on a real marketplace, see **[Olist SQL Analysis](https://github.com/alirezz2030/olist-sql-analysis)** — 550,759 rows from the Olist Brazilian e-commerce dataset, 25 queries and an index benchmark. The project below is an earlier, synthetic-data SQL portfolio piece.

A PostgreSQL portfolio project that models a small sales database and answers 23 business questions with joins, CTEs, window functions and cohort analysis.

Every SQL file in this repository was executed end to end against PostgreSQL 16.4. The result sets in [`results/`](results/) are the unedited outputs, and [`results/verification.md`](results/verification.md) records the run.

> **Data note:** the dataset is **synthetic**, generated deterministically by [`scripts/generate_sample_data.py`](scripts/generate_sample_data.py) with seed 42. It is designed to exercise every query (multi-item orders, four ship modes, order statuses, repeat customers, inactive customers, loss-making products) and is **not** a real company's sales data.

---

## Project at a glance

| | |
|---|---|
| Database | PostgreSQL 13+ (verified on 16.4) |
| Tables | 5: `regions`, `customers`, `products`, `orders`, `order_items` |
| Sample data | 4 regions, 72 customers, 30 products, 600 orders, 1,122 order items |
| Period | 2023-01-02 to 2024-12-28 (24 months) |
| SQL statements | 23 across 6 query files — all verified |
| Revenue definition | `SUM(order_items.sales)` on `Completed` orders only |

---

## Quick start

Requirements: PostgreSQL 13+ and Python 3.10+ with `psycopg2-binary` (see `requirements.txt`).

```bash
python -m pip install -r requirements.txt

# Point these at a database where it is safe to drop/recreate the five project tables
export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=your_password PGDATABASE=postgres

python scripts/run_analysis.py
```

`scripts/run_analysis.py` applies `schema.sql`, loads the five CSVs in `sample_data/` with `COPY`, runs every statement in `queries/*.sql`, and rewrites `results/`.

On Windows PowerShell, set the variables with `$env:PGHOST = "localhost"` etc.; the defaults are `localhost:5432`, user `postgres`, database `postgres`.

### Manual `psql` route

```sql
\i schema.sql
\copy regions     FROM 'sample_data/regions.csv'     WITH (FORMAT csv, HEADER true)
\copy customers   FROM 'sample_data/customers.csv'   WITH (FORMAT csv, HEADER true)
\copy products    FROM 'sample_data/products.csv'    WITH (FORMAT csv, HEADER true)
\copy orders      FROM 'sample_data/orders.csv'      WITH (FORMAT csv, HEADER true)
\copy order_items FROM 'sample_data/order_items.csv' WITH (FORMAT csv, HEADER true)
\i queries/01_sales_overview.sql
```

The load order matters because of the foreign keys. `sample_data/` is already generated and committed; to rebuild it identically run `python scripts/generate_sample_data.py`.

---

## Repository layout

```text
sql-sales-analysis/
├── schema.sql                       # DDL: tables, constraints, generated columns, indexes
├── queries/
│   ├── 01_sales_overview.sql        # KPIs, 12-month trend, ship mode summary
│   ├── 02_regional_performance.sql  # Region sales/profit, ranking, 6-month regional trend
│   ├── 03_product_performance.sql   # Category performance, top 15, loss leaders, discounts
│   ├── 04_customer_analysis.sql     # Segments, CLV, top 10 customers, at-risk customers
│   ├── 05_shipping_analysis.sql     # Ship mode performance, status mix, slow orders
│   └── 06_advanced_queries.sql      # Running total, moving average, ranks, cohorts, order size
├── sample_data/                     # regions, customers, products, orders, order_items CSV
├── scripts/
│   ├── generate_sample_data.py      # Deterministic synthetic data generator (seed 42)
│   └── run_analysis.py              # One-command schema + load + execute + export
├── results/                         # 23 executed result CSVs + verification.md
├── requirements.txt
├── LICENSE                          # MIT
└── README.md
```

---

## Data model

| Table | Grain | Key columns |
|---|---|---|
| `regions` | one row per region | `region_id`, `region_name`, `country` |
| `customers` | one row per customer | `customer_id`, `region_id`, `segment` (`Consumer`, `Corporate`, `Home Office`) |
| `products` | one row per product | `product_id`, `category`, `sub_category`, `unit_price`, `cost` |
| `orders` | one row per order | `order_id`, `customer_id`, `region_id`, `order_date`, `ship_date`, `ship_mode`, `order_status` |
| `order_items` | one row per line item | `order_id`, `product_id`, `quantity`, `list_price`, `unit_cost`, `discount`, generated `sales` and `profit` |

`order_items.sales` is a stored generated column: `ROUND(quantity * list_price * (1 - discount), 2)`.
`order_items.profit` is `ROUND(quantity * list_price * (1 - discount) - quantity * unit_cost, 2)`.

Constraints enforce positive quantities, valid segments/categories/ship modes/statuses, discounts between 0 and 1, and `ship_date >= order_date`.

---

## Query modules

| File | Statements | Questions answered |
|---|---:|---|
| `01_sales_overview.sql` | 3 | Total orders/customers/sales/profit/AOV/margin; last 12 months with MoM growth; order-level sales, profit and AOV by ship mode |
| `02_regional_performance.sql` | 3 | Sales and profit by region; `RANK`/`DENSE_RANK`/`NTILE` by sales and profit; last 6 months of regional sales |
| `03_product_performance.sql` | 4 | Category sales/profit/margin; top 15 products; products with negative total profit; average discount and margin by category |
| `04_customer_analysis.sql` | 4 | Segment totals and per-customer averages; customer-level historic CLV by segment; top 10 customers; customers whose last Completed order was more than 90 days before the latest Completed order |
| `05_shipping_analysis.sql` | 4 | Ship mode sales/profit/AOV/shipping days; order counts by ship mode and status; slow shipments (>3 days) for Completed orders; min/avg/max shipping days by mode |
| `06_advanced_queries.sql` | 5 | Running total of monthly sales; 3-month moving average; product rank within category; year-aware monthly cohort retention; order-size buckets |

All revenue, profit, customer, cohort and shipping-speed metrics exclude `Cancelled`, `Returned` and `Pending` orders unless a statement explicitly says "all statuses". The ship-mode/status table includes all orders and labels its value column `gross_item_value`, because it is not recognised revenue.

---

## Verified findings (synthetic data)

These figures come from the executed result files in `results/`.

**Headline KPIs — Completed orders only** (`results/01_sales_overview_01.csv`)

- 541 orders from 71 customers generated **$96,412.82** of sales and **$11,535.72** of profit — a **11.96%** margin.
- Average order value is **$178.21**.

**Regions** (`results/02_regional_performance_01.csv`)

- **West** is the largest region by sales ($32,505.93) and profit ($4,064.30).
- **South** has the highest margin (14.25%) while **North** has the highest AOV ($222.70) and the lowest margin (9.70%).

**Products** (`results/03_product_performance_02.csv`, `_03.csv`)

- **Technology** leads sales ($44,657.09) but at a 7.75% margin; **Office Supplies** earns the best margin (34.86%).
- The three loss-making products are **Conference Table** (−$603.72), **Portable SSD 1TB** (−$449.44) and **USB-C Docking Station** (−$207.19). Conference Table is the #2 product by sales, so high revenue does not imply healthy profit.
- **Laser Printer** is the top product by sales ($10,549.57, 6.69% margin).

**Customers** (`results/04_customer_analysis_01.csv`, `_02.csv`, `_04.csv`)

- **Consumer** is the largest segment (43 customers, $53,828.96 sales). **Home Office** has the highest average historic customer value at **$1,590.45**, ahead of Corporate ($1,493.01) and Consumer ($1,251.84) — but it rests on only **8 customers** (see [Limitations](#limitations)).
- **34 of 71** active customers have gone more than 90 days since their last Completed order, measured against the latest Completed order date in the dataset (2024-12-28, not today's date).

**Shipping** (`results/05_shipping_analysis_01.csv`, `_04.csv`)

- **Same Day** is fastest (average 0.13 days; a few orders in the synthetic data are deliberately overridden to slow dispatch) but has the lowest AOV ($144.11). **First Class** has the highest AOV ($189.85).
- **Standard Class** carries most orders (289) and sales ($52,811.00).

---

## Recommendations

These three actions follow from the verified results above. Because the dataset is synthetic, treat them as illustrative priorities for a real sales team rather than statistical or causal findings.

1. **Review pricing and unit cost on the three loss-making products.** **Conference Table** (−$603.72 on $9,562.28 sales, −6.31% margin), **Portable SSD 1TB** (−$449.44 on $5,160.57 sales, −8.71% margin) and **USB-C Docking Station** (−$207.19) lose **$1,260.35 combined** (`results/03_product_performance_03.csv`). Conference Table is the **#2 product by sales**, so this is not a niche SKU problem. Audit list price, unit cost and discounting on all three; test price increases or discount caps where margin is negative, and renegotiate cost or delist only if the unit economics cannot be fixed.
   - **Track:** profit, margin and average discount per product (Q3 product queries) after any change.
2. **Protect margin in Technology and Furniture, and lean into Office Supplies.** **Office Supplies earns a 34.86% margin** ($5,527.53 profit on $15,857.63 sales), versus **7.75%** for Technology ($3,460.12 on $44,657.09) and **7.10%** for Furniture ($2,548.07 on $35,898.10) (`results/03_product_performance_01.csv`, `_04.csv`). Average discounts are similar across the three categories (9.04%, 9.66% and 8.71%), so the margin gap points to price/cost structure rather than discounting alone. Review supplier costs and price floors in Technology and Furniture, and feature Office Supplies in bundles and cross-sell.
   - **Track:** category margin and sales mix (Q3 category summary) monthly.
3. **Run a win-back campaign for dormant customers.** **34 of 71 active customers (48%)** have gone more than 90 days since their last Completed order as of the dataset's latest order date, 2024-12-28 (`results/04_customer_analysis_04.csv`). Prioritise the higher-value names on the at-risk list, segment the outreach by past purchase history, and measure reactivation against a control group.
   - **Track:** reactivation rate and revenue from the at-risk cohort; remember the 90-day flag is relative to the dataset snapshot, not today.

---

## Verification

`python scripts/run_analysis.py` completed with **23 of 23 statements returning rows without error** on PostgreSQL 16.4. Row counts and output file names for every statement are in [`results/verification.md`](results/verification.md).

---

## Limitations

- The data is synthetic and small; findings describe this generated dataset, not a real market.
- **Home Office's "highest" average historic customer value ($1,590.45) rests on only 8 customers** (versus 20 Corporate and 43 Consumer), so that ranking is a small-sample result, not a reliable segment conclusion.
- CLV is historical realised sales per customer, not a forward-looking prediction.
- "At-risk" is relative to the last Completed order date in the data, so the dataset behaves like a snapshot rather than a live dashboard.
- Shipping days are calendar days between `order_date` and `ship_date`; there is no carrier scan data, delivery-date estimate, return reason or marketing spend.
- Discount and unit cost are generator inputs, so margin results are only as meaningful as those assumptions.
- No `psql`-based automated test suite is included; `scripts/run_analysis.py` is the repeatable verification runner.

---

## Author

**Alireza** — [github.com/alirezz2030](https://github.com/alirezz2030) · [linkedin.com/in/narimannamjo](https://www.linkedin.com/in/narimannamjo)

Released under the [MIT License](LICENSE).
