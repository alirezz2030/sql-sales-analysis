-- ============================================================
# SQL Sales Analysis — Schema & Data Definition
# ============================================================

-- Drop tables if they exist (for clean re-runs)
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS regions;

-- ============================================================
-- Core Tables
-- ============================================================

CREATE TABLE regions (
    region_id   SERIAL PRIMARY KEY,
    region_name VARCHAR(100) NOT NULL UNIQUE,
    country     VARCHAR(100) NOT NULL
);

CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    first_name    VARCHAR(50) NOT NULL,
    last_name     VARCHAR(50) NOT NULL,
    email         VARCHAR(255) UNIQUE NOT NULL,
    region_id     INT REFERENCES regions(region_id),
    customer_since DATE NOT NULL,
    segment       VARCHAR(50) NOT NULL -- Consumer, Corporate, Home Office
);

CREATE TABLE products (
    product_id    SERIAL PRIMARY KEY,
    product_name  VARCHAR(255) NOT NULL,
    category      VARCHAR(100) NOT NULL, -- Furniture, Office Supplies, Technology
    sub_category  VARCHAR(100) NOT NULL,
    unit_price    DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
    cost          DECIMAL(10, 2) NOT NULL CHECK (cost >= 0)
);

CREATE TABLE orders (
    order_id      SERIAL PRIMARY KEY,
    customer_id   INT NOT NULL REFERENCES customers(customer_id),
    region_id     INT NOT NULL REFERENCES regions(region_id),
    order_date    DATE NOT NULL,
    ship_date     DATE NOT NULL,
    ship_mode     VARCHAR(50) NOT NULL, -- Standard Class, Second Class, Same Day, First Class
    order_status  VARCHAR(20) NOT NULL DEFAULT 'Completed' -- Completed, Pending, Cancelled, Returned
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id      INT NOT NULL REFERENCES orders(order_id),
    product_id    INT NOT NULL REFERENCES products(product_id),
    quantity      INT NOT NULL CHECK (quantity > 0),
    list_price    DECIMAL(10, 2) NOT NULL CHECK (list_price >= 0),
    discount      DECIMAL(5, 2) NOT NULL DEFAULT 0 CHECK (discount >= 0 AND discount <= 1),
    sales         DECIMAL(12, 2) GENERATED ALWAYS AS (quantity * list_price * (1 - discount)) STORED,
    profit        DECIMAL(12, 2) GENERATED ALWAYS AS ((quantity * list_price * (1 - discount)) - (quantity * cost)) STORED
);

-- Indexes for common query patterns
CREATE INDEX idx_orders_order_date ON orders(order_date);
CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_region_id ON orders(region_id);
CREATE INDEX idx_order_items_order_id ON order_items(order_id);
CREATE INDEX idx_order_items_product_id ON order_items(product_id);
CREATE INDEX idx_orders_ship_date ON orders(ship_date);

-- ============================================================
-- End of Schema
-- ============================================================
