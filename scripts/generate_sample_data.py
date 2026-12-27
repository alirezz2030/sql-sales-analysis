#!/usr/bin/env python3
"""Generate the deterministic synthetic sample dataset for this project.

The data are SYNTHETIC (created by this script with random seed 42). They are
designed to exercise every query in queries/ with multiple months, multi-item
orders, all order statuses, seasonal patterns, some at-risk customers, and a
handful of loss-making discounted product lines. They are not real transactions.

Usage:
    python scripts/generate_sample_data.py            # writes sample_data/*.csv
    python scripts/generate_sample_data.py --seed 42 --orders 600 --out-dir sample_data
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import random
from pathlib import Path

SEED = 42
N_ORDERS = 600
N_CUSTOMERS = 72

REGIONS = [
    (1, "West", "United States"),
    (2, "East", "United States"),
    (3, "South", "United States"),
    (4, "North", "United States"),
]

FIRST_NAMES = [
    "Maria", "James", "Ana", "Robert", "Linda", "David", "Sofia", "Emma", "Michael",
    "Amy", "Carlos", "Sarah", "Daniel", "Laura", "Kevin", "Priya", "Omar", "Nina",
    "Thomas", "Grace", "Victor", "Hannah", "Sam", "Elena",
]
LAST_NAMES = [
    "Garcia", "Wilson", "Rodriguez", "Chen", "Thomas", "Kim", "Martinez", "Johnson",
    "Lee", "Brown", "Ruiz", "Williams", "Taylor", "Patel", "Nguyen", "Okafor",
    "Silva", "Muller", "Rossi", "Sato", "Khan", "Lopez", "Clark", "Adams",
]

# (product_id, name, category, sub_category, unit_price, cost, popularity_weight)
PRODUCTS = [
    (101, "Staple Charge Envelopes", "Office Supplies", "Envelopes", 2.99, 1.70, 6),
    (102, "Laser Printer", "Technology", "Printers", 249.99, 214.00, 3),
    (103, "Small Storage Cube", "Technology", "Storage", 8.99, 5.20, 5),
    (104, "International Paper Ream", "Office Supplies", "Paper", 12.99, 7.60, 7),
    (105, "Sierra Collection Bookcase", "Furniture", "Bookcases", 179.99, 148.00, 2),
    (106, "Round Stool", "Furniture", "Chairs", 39.99, 31.00, 3),
    (107, "Stainless Scissors", "Office Supplies", "Supplies", 7.99, 4.60, 5),
    (108, "USB-C Docking Station", "Technology", "Accessories", 159.99, 157.00, 2),
    (109, "Wireless Mouse", "Technology", "Accessories", 24.99, 17.50, 6),
    (110, "Mesh Office Chair", "Furniture", "Chairs", 249.99, 198.00, 2),
    (111, "Heavy-Duty Binder", "Office Supplies", "Binders", 4.99, 3.05, 7),
    (112, "External Hard Drive", "Technology", "Storage", 119.99, 97.00, 3),
    (113, "Conference Table", "Furniture", "Tables", 449.99, 442.00, 1),
    (114, "Gel Pens (12-pack)", "Office Supplies", "Supplies", 8.99, 4.80, 6),
    (115, "24-inch Monitor", "Technology", "Monitors", 189.99, 150.00, 3),
    (116, "Filing Cabinet", "Furniture", "Storage", 129.99, 104.00, 2),
    (117, "Self-Adhesive Labels", "Office Supplies", "Labels", 6.50, 3.70, 5),
    (118, "Compact Keyboard", "Technology", "Accessories", 49.99, 37.50, 4),
    (119, "Desktop Stapler", "Office Supplies", "Supplies", 11.99, 7.20, 5),
    (120, "Ergonomic Footrest", "Furniture", "Accessories", 59.99, 45.00, 3),
    (121, "Packaging Tape", "Office Supplies", "Supplies", 3.25, 1.85, 6),
    (122, "Wi-Fi Router", "Technology", "Networking", 89.99, 71.00, 4),
    (123, "Standing Desk Converter", "Furniture", "Tables", 299.00, 246.00, 2),
    (124, "Hardcover Notebook", "Office Supplies", "Paper", 5.49, 3.20, 6),
    (125, "Noise-Cancelling Headset", "Technology", "Accessories", 59.99, 48.00, 4),
    (126, "Magazine File Box", "Office Supplies", "Storage", 15.99, 9.80, 5),
    (127, "HD Webcam", "Technology", "Accessories", 69.99, 57.00, 3),
    (128, "Portable SSD 1TB", "Technology", "Storage", 129.99, 127.50, 3),
    (129, "Bookshelf, 5-Shelf", "Furniture", "Bookcases", 89.99, 73.00, 2),
    (130, "Desktop Organizer", "Office Supplies", "Storage", 18.99, 11.50, 5),
]

SHIP_MODES = [
    ("Standard Class", 0.52, (3, 7)),
    ("Second Class", 0.20, (2, 4)),
    ("First Class", 0.17, (1, 3)),
    ("Same Day", 0.11, (0, 0)),
]

STATUS_WEIGHTS = [
    ("Completed", 0.88),
    ("Cancelled", 0.05),
    ("Returned", 0.04),
    ("Pending", 0.03),
]

SEGMENT_WEIGHTS = [
    ("Consumer", 0.50),
    ("Corporate", 0.32),
    ("Home Office", 0.18),
]

DISCOUNTS = [
    (0.00, 0.30),
    (0.05, 0.18),
    (0.10, 0.16),
    (0.15, 0.14),
    (0.20, 0.10),
    (0.25, 0.08),
    (0.30, 0.04),
]

MONTH_WEIGHTS = {
    1: 0.88, 2: 0.90, 3: 0.96, 4: 0.95, 5: 1.00, 6: 0.98,
    7: 0.94, 8: 0.97, 9: 1.02, 10: 1.06, 11: 1.22, 12: 1.32,
}


def weighted_choice(rng: random.Random, choices):
    """choices: list of (value, weight) tuples."""
    values = [c[0] for c in choices]
    weights = [c[1] for c in choices]
    return rng.choices(values, weights=weights, k=1)[0]


def daterange_months(start_year: int, start_month: int, n_months: int):
    y, m = start_year, start_month
    for _ in range(n_months):
        yield y, m
        m += 1
        if m == 13:
            y, m = y + 1, 1


def generate(seed: int = SEED, n_orders: int = N_ORDERS, n_customers: int = N_CUSTOMERS):
    rng = random.Random(seed)

    regions = list(REGIONS)

    # --- Customers -------------------------------------------------------
    customers = []
    active_until = {}
    for i in range(1, n_customers + 1):
        first = FIRST_NAMES[(i - 1) % len(FIRST_NAMES)]
        last = LAST_NAMES[((i - 1) // len(FIRST_NAMES) + (i - 1) * 5) % len(LAST_NAMES)]
        email = f"{first.lower()}.{last.lower()}{i}@example.com"
        region_id = rng.randint(1, len(regions))
        since = dt.date(2020, 1, 1) + dt.timedelta(days=rng.randint(0, 1000))
        segment = weighted_choice(rng, SEGMENT_WEIGHTS)
        customers.append({
            "customer_id": i,
            "first_name": first,
            "last_name": last,
            "email": email,
            "region_id": region_id,
            "customer_since": since.isoformat(),
            "segment": segment,
        })
        # Make ~25% of customers inactive for the last 3-12 months so the
        # at-risk query returns real rows; keep most customers active.
        r = rng.random()
        if r < 0.12:
            active_until[i] = dt.date(2023, 12, 31) - dt.timedelta(days=rng.randint(0, 240))
        elif r < 0.27:
            active_until[i] = dt.date(2024, 8, 31) - dt.timedelta(days=rng.randint(0, 180))
        else:
            active_until[i] = dt.date(2024, 12, 31)
    # Ensure every customer became a customer before the order window starts
    # and that their active end is after their customer_since.
    for c in customers:
        since = dt.date.fromisoformat(c["customer_since"])
        cid = c["customer_id"]
        if active_until[cid] <= since + dt.timedelta(days=30):
            active_until[cid] = dt.date(2023, 12, 31)

    products = [
        {
            "product_id": pid, "product_name": name, "category": cat,
            "sub_category": sub, "unit_price": price, "cost": cost, "_weight": w,
        }
        for pid, name, cat, sub, price, cost, w in PRODUCTS
    ]
    product_weights = [p["_weight"] for p in products]

    # --- Orders ----------------------------------------------------------
    # 24 months: 2023-01 through 2024-12, with a mild upward trend and Q4 seasonality.
    months = list(daterange_months(2023, 1, 24))
    month_weights = []
    for idx, (y, m) in enumerate(months):
        month_weights.append((1 + 0.008 * idx) * MONTH_WEIGHTS[m])

    orders = []
    order_items = []
    item_id = 1
    order_date_choices = []

    for oid in range(1001, 1001 + n_orders):
        month = rng.choices(months, weights=month_weights, k=1)[0]
        y, m = month
        day = rng.randint(1, 28)
        order_date = dt.date(y, m, day)

        eligible = [
            c["customer_id"] for c in customers
            if dt.date.fromisoformat(c["customer_since"]) <= order_date <= active_until[c["customer_id"]]
        ]
        if not eligible:
            eligible = [c["customer_id"] for c in customers]
        # Slight preference for a subset of "loyal" customers (low ids) to
        # create a realistic repeat-customer distribution.
        weights = [1.6 if cid <= 20 else 1.0 for cid in eligible]
        customer_id = rng.choices(eligible, weights=weights, k=1)[0]
        customer = customers[customer_id - 1]

        status = weighted_choice(rng, STATUS_WEIGHTS)
        ship_mode = weighted_choice(rng, [(s[0], s[1]) for s in SHIP_MODES])
        lo, hi = next((rng_pair for name, _, rng_pair in SHIP_MODES if name == ship_mode))
        ship_days = rng.randint(lo, hi)
        ship_date = order_date + dt.timedelta(days=ship_days)
        # Ensure a few slower shipments exist for the >3 day delay query.
        if rng.random() < 0.08 and ship_days <= 3:
            ship_date = order_date + dt.timedelta(days=rng.randint(4, 7))

        orders.append({
            "order_id": oid,
            "customer_id": customer_id,
            "region_id": customer["region_id"],
            "order_date": order_date.isoformat(),
            "ship_date": ship_date.isoformat(),
            "ship_mode": ship_mode,
            "order_status": status,
        })

        n_items = weighted_choice(rng, [(1, 0.42), (2, 0.33), (3, 0.17), (4, 0.08)])
        chosen_indices = []
        # weighted sampling without replacement
        pool = list(range(len(products)))
        pool_weights = list(product_weights)
        for _ in range(n_items):
            pick = rng.choices(range(len(pool)), weights=pool_weights, k=1)[0]
            chosen_indices.append(pool.pop(pick))
            pool_weights.pop(pick)

        for p_idx in chosen_indices:
            p = products[p_idx]
            if p["category"] == "Office Supplies":
                qty = rng.choices([1, 2, 3, 4, 5, 6, 8, 10], weights=[.20, .18, .15, .12, .10, .10, .08, .07], k=1)[0]
            else:
                qty = rng.choices([1, 2, 3], weights=[.64, .25, .11], k=1)[0]
            discount = weighted_choice(rng, DISCOUNTS)
            order_items.append({
                "order_item_id": item_id,
                "order_id": oid,
                "product_id": p["product_id"],
                "quantity": qty,
                "list_price": f"{p['unit_price']:.2f}",
                "unit_cost": f"{p['cost']:.2f}",
                "discount": f"{discount:.2f}",
            })
            item_id += 1

    return regions, customers, products, orders, order_items


def write_csv(path: Path, fieldnames, rows):
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        for row in rows:
            writer.writerow(row)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", default=str(Path(__file__).resolve().parent.parent / "sample_data"))
    parser.add_argument("--seed", type=int, default=SEED)
    parser.add_argument("--orders", type=int, default=N_ORDERS)
    args = parser.parse_args()

    out = Path(args.out_dir)
    out.mkdir(parents=True, exist_ok=True)
    regions, customers, products, orders, order_items = generate(seed=args.seed, n_orders=args.orders)

    write_csv(out / "regions.csv", ["region_id", "region_name", "country"],
              [{"region_id": r[0], "region_name": r[1], "country": r[2]} for r in regions])
    write_csv(out / "customers.csv", ["customer_id", "first_name", "last_name", "email", "region_id", "customer_since", "segment"], customers)
    write_csv(out / "products.csv", ["product_id", "product_name", "category", "sub_category", "unit_price", "cost"],
              [{**p, "unit_price": f"{p['unit_price']:.2f}", "cost": f"{p['cost']:.2f}"} for p in products])
    write_csv(out / "orders.csv", ["order_id", "customer_id", "region_id", "order_date", "ship_date", "ship_mode", "order_status"], orders)
    write_csv(out / "order_items.csv", ["order_item_id", "order_id", "product_id", "quantity", "list_price", "unit_cost", "discount"], order_items)

    print(f"Wrote synthetic sample data to {out}")
    print(f"  regions={len(regions)} customers={len(customers)} products={len(products)} orders={len(orders)} order_items={len(order_items)}")
    print("  NOTE: synthetic data generated deterministically; not real transactions.")


if __name__ == "__main__":
    main()

