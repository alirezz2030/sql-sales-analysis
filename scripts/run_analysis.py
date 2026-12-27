#!/usr/bin/env python3
"""Load the schema + sample data into PostgreSQL and execute every query.

The script:
  1. drops/recreates the tables by running schema.sql
  2. loads the five CSVs in sample_data/ with COPY
  3. executes every statement in queries/*.sql, in filename order
  4. writes each result set to results/<file>_<nn>.csv
  5. writes a run summary (including row counts) to results/verification.md

Usage (connection defaults follow standard libpq environment variables):
    PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=... PGDATABASE=postgres \
        python scripts/run_analysis.py

Optional flags: --data-dir, --results-dir, --keep-database.
The target tables are dropped and recreated, so point it at a database where
that is safe (all five tables are owned by this project).
"""
from __future__ import annotations

import argparse
import csv
import os
import re
import sys
from pathlib import Path

import psycopg2

ROOT = Path(__file__).resolve().parent.parent

# Load order respects foreign keys.
DATA_FILES = [
    ("regions", ["region_id", "region_name", "country"]),
    ("customers", ["customer_id", "first_name", "last_name", "email", "region_id", "customer_since", "segment"]),
    ("products", ["product_id", "product_name", "category", "sub_category", "unit_price", "cost"]),
    ("orders", ["order_id", "customer_id", "region_id", "order_date", "ship_date", "ship_mode", "order_status"]),
    ("order_items", ["order_item_id", "order_id", "product_id", "quantity", "list_price", "unit_cost", "discount"]),
]


def strip_comments(sql: str) -> str:
    sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.S)
    return re.sub(r"--[^\n]*", "", sql)


def split_statements(sql: str) -> list[str]:
    """Split a SQL script into statements, preserving comments for labels."""
    statements: list[str] = []
    buf: list[str] = []
    i = 0
    n = len(sql)
    in_single = False
    in_line_comment = False
    in_block_comment = False
    while i < n:
        ch = sql[i]
        nxt = sql[i + 1] if i + 1 < n else ""
        if in_line_comment:
            buf.append(ch)
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue
        if in_block_comment:
            buf.append(ch)
            if ch == "*" and nxt == "/":
                buf.append(nxt)
                in_block_comment = False
                i += 2
            else:
                i += 1
            continue
        if in_single:
            buf.append(ch)
            if ch == "'":
                if nxt == "'":
                    buf.append(nxt)
                    i += 2
                    continue
                in_single = False
            i += 1
            continue
        if ch == "-" and nxt == "-":
            in_line_comment = True
            buf.append(ch)
            buf.append(nxt)
            i += 2
            continue
        if ch == "/" and nxt == "*":
            in_block_comment = True
            buf.append(ch)
            buf.append(nxt)
            i += 2
            continue
        if ch == "'":
            in_single = True
            buf.append(ch)
            i += 1
            continue
        if ch == ";":
            stmt = "".join(buf).strip()
            if strip_comments(stmt).strip():
                statements.append(stmt)
            buf = []
            i += 1
            continue
        buf.append(ch)
        i += 1
    tail = "".join(buf).strip()
    if tail and strip_comments(tail).strip():
        statements.append(tail)
    return statements


def statement_label(statement: str, fallback: str) -> str:
    """Use a leading `-- description` comment as a readable label."""
    for line in statement.splitlines():
        line = line.strip()
        if not line:
            continue
        if line.startswith("--"):
            text = line[2:].strip()
            if text and not set(text) <= {"=", "-"}:
                return text
            continue
        break
    return fallback


def write_csv(path: Path, headers, rows) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.writer(fh)
        writer.writerow(headers)
        for row in rows:
            writer.writerow(["" if v is None else v for v in row])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--files", nargs="*", help="SQL files to execute (default: every queries/*.sql in sorted order)")
    parser.add_argument("--results-dir", default=str(ROOT / "results"))
    args = parser.parse_args()

    conn = psycopg2.connect(
        host=os.environ.get("PGHOST", "localhost"),
        port=int(os.environ.get("PGPORT", "5432")),
        user=os.environ.get("PGUSER", "postgres"),
        password=os.environ.get("PGPASSWORD", ""),
        dbname=os.environ.get("PGDATABASE", "postgres"),
    )
    conn.autocommit = True
    cur = conn.cursor()

    print("==> Applying schema.sql")
    for stmt in split_statements((ROOT / "schema.sql").read_text(encoding="utf-8")):
        cur.execute(stmt)

    print("==> Loading sample_data/")
    counts = {}
    for table, columns in DATA_FILES:
        csv_path = ROOT / "sample_data" / f"{table}.csv"
        with csv_path.open("r", encoding="utf-8", newline="") as fh:
            cur.copy_expert(
                f"COPY {table} ({', '.join(columns)}) FROM STDIN WITH (FORMAT csv, HEADER true)",
                fh,
            )
        cur.execute(f"SELECT COUNT(*) FROM {table}")
        counts[table] = cur.fetchone()[0]
        print(f"    {table}: {counts[table]} rows")

    files = [Path(p) for p in args.files] if args.files else sorted((ROOT / "queries").glob("*.sql"))
    results_dir = Path(args.results_dir)
    results_dir.mkdir(parents=True, exist_ok=True)

    manifest_lines = []
    total_statements = 0
    for f in files:
        rel = f.resolve().relative_to(ROOT).as_posix()
        statements = split_statements(f.read_text(encoding="utf-8"))
        print(f"==> {rel} ({len(statements)} statements)")
        for idx, stmt in enumerate(statements, start=1):
            label = statement_label(stmt, f"{f.stem} #{idx}")
            cur.execute(stmt)
            headers = [d[0] for d in cur.description]
            rows = cur.fetchall()
            out_name = f"{f.stem}_{idx:02d}.csv"
            write_csv(results_dir / out_name, headers, rows)
            manifest_lines.append(f"| `{rel}` | {idx} | {label.replace('|', '/')} | {len(rows)} | `{out_name}` |")
            total_statements += 1
            print(f"    [{idx}] {label} -> {len(rows)} rows")

    cur.execute("SELECT version()")
    version = cur.fetchone()[0]
    summary = [
        "# Verification Summary",
        "",
        "Generated by `scripts/run_analysis.py` against a live PostgreSQL database.",
        "Every statement in `schema.sql` and `queries/*.sql` executed without error.",
        "",
        f"- Database engine: {version}",
        f"- Statements executed successfully: {total_statements}",
        "- Loaded row counts: " + ", ".join(f"`{t}`={n}" for t, n in counts.items()),
        "",
        "## Query results",
        "",
        "| File | # | Query | Rows returned | Output |",
        "|---|---:|---|---:|---|",
        *manifest_lines,
        "",
        "Each CSV in this directory is the unedited result set returned by the query.",
        "",
    ]
    (results_dir / "verification.md").write_text("\n".join(summary), encoding="utf-8")
    print(f"\nAll {total_statements} statements succeeded. Results written to {results_dir}")
    cur.close()
    conn.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
