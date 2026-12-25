# 📊 SQL Sales Analysis Portfolio Project

An end-to-end **SQL-based sales data analysis** project designed for a data analyst portfolio. Includes database schema (DDL), sample data, and 6 analytical query modules covering KPIs, regional performance, product analysis, customer segmentation, shipping metrics, and advanced window functions.

<p align="center">
  <img src="https://img.shields.io/badge/SQL-PostgreSQL-blue?style=for-the-badge&logo=postgresql" />
  <img src="https://img.shields.io/badge/Analysis-Data%20Analysis-green?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Level-Intermediate-orange?style=for-the-badge" />
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" />
</p>

---

## 📖 Project Overview

This project demonstrates practical SQL skills for sales analysis using a realistic e-commerce dataset. It covers:

- **Database Design**: Normalized schema with 5 core tables (regions, customers, products, orders, order_items)
- **KPI Dashboard Queries**: Total sales, profit, orders, customers, profit margin, AOV
- **Time-Series Analysis**: Monthly trends, MoM growth, running totals, moving averages
- **Regional Performance**: Sales/profit by region, quartile ranking, monthly regional trends
- **Product Analysis**: Category performance, top products, loss leaders, discount impact
- **Customer Segmentation**: Segment analysis, CLV, top customers, at-risk customer identification
- **Shipping Analysis**: Ship mode performance, delivery delays, average shipping days
- **Advanced SQL**: CTEs, window functions (RANK, DENSE_RANK, NTILE, running totals, moving averages), cohort analysis

---

## 🗂️ Repository Structure

```
sql-sales-analysis/
│
├── schema.sql                  # Database DDL (CREATE TABLE, indexes, constraints)
├── sample_data.csv             # Sample sales data (15 records for testing)
├── requirements.txt            # Python dependencies (optional analysis scripts)
├── .gitignore
├── README.md
│
├── queries/
│   ├── 01_sales_overview.sql           # KPIs, monthly trends, ship mode summary
│   ├── 02_regional_performance.sql     # Regional sales/profit, ranking, trends
│   ├── 03_product_performance.sql      # Category performance, top products, loss leaders
│   ├── 04_customer_analysis.sql        # Segments, CLV, top customers, at-risk
│   ├── 05_shipping_analysis.sql        # Ship mode performance, delays
│   └── 06_advanced_queries.sql         # Window functions, CTEs, cohort analysis
│
└── analysis/                     # Optional: Python scripts for EDA/visualization
    └── .gitkeep
```

---

## 🚀 Getting Started

### 1. Set Up the Database (PostgreSQL)

```bash
# Connect to your PostgreSQL instance
psql -U postgres -d your_database

# Create the schema
\i schema.sql

# Load sample data (optional)
\copy orders FROM 'sample_data.csv' DELIMITER ',' CSV HEADER;
```

### 2. Run the Analysis Queries

Each query file in `queries/` is self-contained. Run them individually:

```bash
psql -U postgres -d your_database -f queries/01_sales_overview.sql
psql -U postgres -d your_database -f queries/02_regional_performance.sql
# ... and so on
```

### 3. Python Analysis (Optional)

Install dependencies and run exploratory analysis:

```bash
pip install -r requirements.txt
python analysis/explore_sales.py
```

---

## 🔍 Sample Queries Included

| File | What It Answers |
|------|-----------------|
| `01_sales_overview.sql` | Total sales, profit, orders, MoM growth, AOV by ship mode |
| `02_regional_performance.sql` | Sales by region/country, ranking, quartiles, monthly regional trends |
| `03_product_performance.sql` | Category performance, top 15 products, loss leaders, discount impact |
| `04_customer_analysis.sql` | Segment analysis, customer lifetime value (CLV), top customers, at-risk customers |
| `05_shipping_analysis.sql` | Ship mode performance, average delivery days, delayed orders |
| `06_advanced_queries.sql` | Running totals, 3-month moving average, product ranking within category, customer cohorts, order size buckets |

---

## 🛠️ Technologies Used

- **SQL** (PostgreSQL dialect)
- **Database Design**: Normalization, primary/foreign keys, CHECK constraints, generated columns
- **Advanced SQL**: CTEs, window functions, ranking, running totals, moving averages, cohort analysis
- **Python** (optional): pandas, numpy, matplotlib for further EDA

---

## 📈 Example Insights You Can Generate

- Which region drives the most sales and profit?
- What is the month-over-month sales growth rate?
- Which products are losing money despite high sales volume?
- Which customer segment has the highest lifetime value?
- Which customers are at risk of churn (no order in 90+ days)?
- Which shipping mode is most profitable vs. fastest?
- What is the 3-month moving average of sales?

---

## 👤 Author

**Alireza** — Data Analyst / SQL Enthusiast

GitHub: [github.com/alirezz2030](https://github.com/alirezz2030)  
LinkedIn: [linkedin.com/in/narimannamjo](https://www.linkedin.com/in/narimannamjo)

---

## 🔗 Share

If you found this project useful, feel free to share it:

[![Share on LinkedIn](https://img.shields.io/badge/Share%20on-LinkedIn-blue?style=for-the-badge&logo=linkedin)](https://www.linkedin.com/shareArticle?mini=true&url=https://github.com/alirezz2030/sql-sales-analysis&title=SQL%20Sales%20Analysis&summary=An%20end-to-end%20SQL-based%20sales%20data%20analysis%20portfolio%20project%20with%20DDL%2C%20sample%20data%2C%20and%206%20analytical%20query%20modules.&source=https://github.com/alirezz2030)

---

## 📄 License

This project is open-source and available under the **MIT License**.
