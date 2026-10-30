#!/usr/bin/env python3

import csv
import glob
import math
import statistics
from collections import defaultdict

INPUT_PATTERN = "task2/results/flags_*_bench_*/raw.csv"
OUTPUT_FILE = "task2/results/flags_summary.csv"

CONFIGS = [
    (20000, 50),
    (50000, 300),
    (2000, 2000),
]

rows = []

for path in glob.glob(INPUT_PATTERN):
    with open(path, newline="") as f:
        rows.extend(csv.DictReader(f))

if not rows:
    raise SystemExit("No flag benchmark raw.csv files found.")

# Store all measured total times for each compiler/flag/config
times = defaultdict(list)

for row in rows:
    key = (
        row["compiler"],
        row["flagset"],
        int(row["N"]),
        int(row["p"]),
    )
    times[key].append(float(row["total_s"]))

# Median time for each compiler/flag/config
medians = {
    key: statistics.median(values)
    for key, values in times.items()
}

compilers = sorted({key[0] for key in medians})
output_rows = []

for compiler in compilers:

    flagsets = sorted({
        key[1]
        for key in medians
        if key[0] == compiler
    })

    # Best time observed for each configuration
    best_by_config = {}

    for N, p in CONFIGS:
        candidates = [
            medians[(compiler, flag, N, p)]
            for flag in flagsets
            if (compiler, flag, N, p) in medians
        ]

        if candidates:
            best_by_config[(N, p)] = min(candidates)

    ranking = []

    for flag in flagsets:

        ratios = []
        config_times = {}

        for N, p in CONFIGS:
            key = (compiler, flag, N, p)

            if key not in medians:
                continue

            value = medians[key]
            config_times[(N, p)] = value
            ratios.append(value / best_by_config[(N, p)])

        if not ratios:
            continue

        # Geometric mean prevents the large scenario from dominating
        score = math.exp(
            sum(math.log(ratio) for ratio in ratios) / len(ratios)
        )

        ranking.append((score, flag, config_times))

    ranking.sort()

    for rank, (score, flag, config_times) in enumerate(ranking, 1):

        output_rows.append({
            "compiler": compiler,
            "rank": rank,
            "flagset": flag,
            "median_20000x50_s":
                f"{config_times.get((20000, 50), float('nan')):.6f}",
            "median_50000x300_s":
                f"{config_times.get((50000, 300), float('nan')):.6f}",
            "median_2000x2000_s":
                f"{config_times.get((2000, 2000), float('nan')):.6f}",
            "normalized_score": f"{score:.4f}",
            "selected": "YES" if rank == 1 else "",
        })

fields = [
    "compiler",
    "rank",
    "flagset",
    "median_20000x50_s",
    "median_50000x300_s",
    "median_2000x2000_s",
    "normalized_score",
    "selected",
]

with open(OUTPUT_FILE, "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=fields)
    writer.writeheader()
    writer.writerows(output_rows)

print(f"Written: {OUTPUT_FILE}")

for compiler in compilers:
    print(f"\n=== {compiler.upper()} ===")

    selected = [
        row for row in output_rows
        if row["compiler"] == compiler and row["rank"] <= 3
    ]

    for row in selected:
        print(
            f'{row["rank"]}. {row["flagset"]:<24} '
            f'score={row["normalized_score"]} | '
            f'20k×50={row["median_20000x50_s"]} s | '
            f'50k×300={row["median_50000x300_s"]} s | '
            f'2k×2k={row["median_2000x2000_s"]} s'
        )
