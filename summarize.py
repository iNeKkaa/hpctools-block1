#!/usr/bin/env python3
import csv
import statistics
from collections import defaultdict

src = "results/benchmark_raw.csv"
dst = "results/benchmark_summary.csv"

groups = defaultdict(list)
with open(src, newline="") as f:
    for row in csv.DictReader(f):
        key = (row["compiler"], row["opt"], row["solver"], row["N"], row["p"])
        groups[key].append(row)

fields = ["compiler", "opt", "solver", "N", "p", "runs",
          "mean_xtx_s", "mean_xty_s", "mean_solver_s", "mean_total_s",
          "std_total_s", "mean_max_error", "mean_rms_error"]

with open(dst, "w", newline="") as f:
    out = csv.writer(f)
    out.writerow(fields)
    for key in sorted(groups):
        rows = groups[key]
        vals = lambda name: [float(r[name]) for r in rows]
        totals = vals("total_s")
        out.writerow([
            *key, len(rows),
            f"{statistics.mean(vals('xtx_s')):.6f}",
            f"{statistics.mean(vals('xty_s')):.6f}",
            f"{statistics.mean(vals('solver_s')):.6f}",
            f"{statistics.mean(totals):.6f}",
            f"{statistics.stdev(totals):.6f}" if len(totals) > 1 else "0.000000",
            f"{statistics.mean(vals('max_error')):.6e}",
            f"{statistics.mean(vals('rms_error')):.6e}",
        ])

print(dst)
