"""
Project 2 - Hospital Patient Admissions & Readmissions (SQL + Power BI)
Runs the whole SQL pipeline and exports result files.

Usage (from the project root folder):
    pip install pymysql pandas
    python scripts/run_pipeline.py --user root --password YOUR_PASSWORD

Steps:
    1. sql/01_schema.sql                -> create database and tables
    2. sql/02_load_and_transform.sql    -> load CSV, clean, transform
    3. sql/05_powerbi_views.sql         -> reporting views
    4. sql/03_data_quality_checks.sql   -> export to outputs/data_quality/
    5. sql/04_analysis_queries.sql      -> export to outputs/analysis/
    6. export the two views as CSV files for Power BI -> data/powerbi_tables/
"""
import argparse
import csv
import os
import re

import pymysql

parser = argparse.ArgumentParser()
parser.add_argument("--host", default="localhost")
parser.add_argument("--port", type=int, default=3306)
parser.add_argument("--user", default="root")
parser.add_argument("--password", default="")
parser.add_argument("--socket", default=None, help="unix socket path (optional)")
args = parser.parse_args()

conn_kwargs = dict(user=args.user, password=args.password, local_infile=True, autocommit=True)
if args.socket:
    conn_kwargs["unix_socket"] = args.socket
else:
    conn_kwargs.update(host=args.host, port=args.port)
conn = pymysql.connect(**conn_kwargs)
cur = conn.cursor()
cur.execute("SET GLOBAL local_infile = 1")


def read_blocks(path):
    """Split a SQL file into (name, [statements]). A new block starts at '-- Qxx:' or '-- DQxx:' marker lines."""
    blocks, name, lines = [], "setup", []
    for line in open(path, encoding="utf-8"):
        m = re.match(r"--\s*((?:DQ|Q)\d+):\s*(.*)", line)
        if m:
            blocks.append((name, "\n".join(lines)))
            name, lines = f"{m.group(1).lower()}_{re.sub(r'[^a-z0-9]+', '_', m.group(2).lower()).strip('_')[:32].strip('_')}", []
        elif not line.strip().startswith("--"):
            lines.append(line.rstrip("\n"))
    blocks.append((name, "\n".join(lines)))
    return [(n, [s.strip() for s in body.split(";") if s.strip()]) for n, body in blocks]


def run_file(path):
    for _, statements in read_blocks(path):
        for stmt in statements:
            cur.execute(stmt)
    print("ran", path)


def export_blocks(path, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for name, statements in read_blocks(path):
        if name == "setup":
            for stmt in statements:
                cur.execute(stmt)
            continue
        for stmt in statements:
            cur.execute(stmt)
            if cur.description:
                with open(os.path.join(out_dir, name + ".csv"), "w", newline="", encoding="utf-8") as f:
                    w = csv.writer(f)
                    w.writerow([d[0] for d in cur.description])
                    w.writerows(cur.fetchall())
                print("exported", name)


run_file("sql/01_schema.sql")
run_file("sql/02_load_and_transform.sql")
run_file("sql/05_powerbi_views.sql")
export_blocks("sql/03_data_quality_checks.sql", "outputs/data_quality")
export_blocks("sql/04_analysis_queries.sql", "outputs/analysis")

os.makedirs("data/powerbi_tables", exist_ok=True)
cur.execute("USE hospital_readmissions")
for view in ("vw_encounter_details", "vw_medications_flat"):
    cur.execute(f"SELECT * FROM {view}")
    with open(f"data/powerbi_tables/{view}.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow([d[0] for d in cur.description])
        w.writerows(cur.fetchall())
    print("exported", view)
conn.close()
print("Pipeline finished.")
