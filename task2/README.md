# Block 1 — Task 2: Profiling and Optimization

This directory contains the profiling, correctness checks, compiler flag study and performance results for Task 2.

The starting point is the sequential linear regression implementation from Task 1. The program solves the normal equations

(X^T X) beta = X^T y

using either Gaussian elimination or Gauss-Jordan elimination.

## Optimization steps

The code was optimized progressively so that the effect of each modification could be measured separately.

| Version | Modification | Commit |
|---|---|---|
| V0 | Task 1 kernels | `52e7609` |
| V1 | Exploit symmetry of X^T X | `6cb681b` |
| V2 | Traverse X row by row in compute_XtX | `ecae1ac` |
| V3 | Add cache blocking | `af0b4ce` |
| V4 | Add restrict and process four rows at a time | `684e82d` |
| V5 | Traverse X row by row in compute_Xty | `950ddd5` |

The Task 1 baseline commit is `28cad85`.

## Experimental setup

All measurements were performed on Finis Terrae III using one CPU core on `ilk` nodes.

The same three configurations as Task 1 were used:

| Configuration | N | p |
|---|---:|---:|
| 1 | 20,000 | 50 |
| 2 | 50,000 | 300 |
| 3 | 2,000 | 2,000 |

Unless otherwise specified, benchmarks use:

- 5 runs per case
- seed 42
- noise standard deviation 0.5
- GCC 10.1.0, ICC 2021.3.0 and ICX 2021.3.0 from the `cesga/2020` software stack

Timing runs are performed without profiling tools.

## Correctness

`tests/test_kernels.c` compares the optimized `compute_XtX` and `compute_Xty` kernels with independent reference implementations.

`tests/check_numeric.c` performs numerical comparisons on the three full problem sizes and checks both linear-system solvers.

The tested flag sets pass the 38 kernel checks on GCC, ICC and ICX. Small floating-point differences are expected because some optimizations change the order of additions.

## Profiling

The profiling campaign uses:

- perf stat
- perf record / perf report / perf annotate
- gprof
- Intel VTune hotspots
- compiler vectorization reports

The initial implementation is strongly memory-bound and spends most of its execution time inside `compute_XtX`.

After optimization, cache behaviour and instruction throughput improve substantially and both `compute_XtX` and `compute_Xty` contain vectorized loops.

Compact summary:

`results/profile_summary.csv`

## Compiler flag study

Several compiler flag combinations were benchmarked on the final code.

Final selected flags:

GCC:
`-O3 -march=native -funroll-loops`

ICC:
`-O2 -march=native`

ICX:
`-O2 -march=native`

The selected configurations are also stored in:

`flags/best.flags`

Readable summaries:

`results/flags_summary.csv`

`results/flags_confirmation.csv`

## Performance evolution

The successive code versions were benchmarked with GCC using the same compiler flags and on the same node.

| Configuration | V0 median | V5 median | Speedup |
|---|---:|---:|---:|
| 20,000 x 50 | 0.306653 s | 0.005545 s | 55.30x |
| 50,000 x 300 | 24.392455 s | 0.360058 s | 67.75x |
| 2,000 x 2,000 | 22.135839 s | 2.216027 s | 9.99x |

The largest improvement comes from V2, which changes the traversal order of X and greatly improves memory locality.

Detailed values:

`results/versions_summary.csv`

## Final compiler comparison

The final code was benchmarked with the selected flags for GCC, ICC and ICX, using both Gaussian and Gauss-Jordan solvers.

ICC gives the lowest median total time in all six final cases.

Gaussian solver:

| Configuration | GCC | ICC | ICX |
|---|---:|---:|---:|
| 20,000 x 50 | 0.005493 s | 0.004514 s | 0.005331 s |
| 50,000 x 300 | 0.358734 s | 0.230231 s | 0.291618 s |
| 2,000 x 2,000 | 2.589301 s | 2.528950 s | 2.707510 s |

For the largest configuration, the solver becomes a significant part of the execution time and limits the total speedup.

Full final comparison:

`results/final_summary.csv`

## Main Task 2 files

- `flags/`: compiler flag sets and selected final flags
- `scripts/`: benchmark, correctness and profiling scripts
- `slurm/`: SLURM launchers
- `tests/`: correctness and numerical validation tests
- `results/`: benchmark and profiling results
- `report/`: final report
