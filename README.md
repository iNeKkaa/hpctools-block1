# Block 1 — Sequential Linear Regression Baseline

**Authors:** Antoine Metz (@iNeKkaa) and Thierry Berard (@ThryB64)

## Implementation

The program solves linear regression with the normal equations:

```text
(X^T X) beta = X^T y
```

`X^T X` and `X^T y` are computed with direct sequential loops. The linear system can then be solved with:

- Gaussian elimination with partial pivoting and back substitution;
- Gauss-Jordan elimination with partial pivoting.

No blocking, explicit parallelism or manual SIMD optimization is used in this baseline.

## Benchmark

The benchmark was run on Finis Terrae III with the `cesga/2020` software stack.

Compilers and optimization levels:

- GCC 10.1.0, ICC 2021.3.0 and ICX 2021.3.0;
- `-O0`, `-O2`, `-O3` and `-Ofast`;
- `-march=native` for every level above `-O0`.

Problem sizes:

| Config | N | p |
|---|---:|---:|
| 1 | 20,000 | 50 |
| 2 | 50,000 | 300 |
| 3 | 2,000 | 2,000 |

Each compiler / optimization / solver / configuration combination was run 5 times, giving 360 executions in total.

The main benchmark used seed `42` and `noise_std = 0.5`. Timing starts after allocation and data generation and includes `X^T X`, `X^T y` and the solver.

Main job:

```text
Job ID: 10305505
Runs per case: 5
Wall time: 01:38:35
CPU efficiency: 99.66 %
```

Raw measurements are in `results/benchmark_raw.csv`. The means and sample standard deviations are in `results/benchmark_summary.csv`.

## Correctness check

Because the timed benchmark uses noisy observations, a separate run with `noise_std = 0` was used to check the two solvers against `beta_true`.

Using GCC `-O2`:

| Configuration | Gaussian max error | Gauss-Jordan max error |
|---|---:|---:|
| 20,000 x 50 | 0.000000 | 0.000000 |
| 50,000 x 300 | 0.000000 | 0.000000 |
| 2,000 x 2,000 | 0.000001 | 0.000001 |

The RMS error was printed as `0.000000` for all six runs. The same check can be reproduced with `correctness.slurm`.

## Results

The values below are mean total time ± sample standard deviation over the 5 original runs.

### Configuration 1 — N = 20,000, p = 50

| Compiler | Opt. | Gaussian (s) | Gauss-Jordan (s) |
|---|---|---:|---:|
| gcc | `O0` | 0.3344 ± 0.0002 | 0.3344 ± 0.0001 |
| gcc | `O2` | 0.2351 ± 0.0002 | 0.2352 ± 0.0001 |
| gcc | `O3` | 0.2352 ± 0.0003 | 0.2353 ± 0.0002 |
| gcc | `Ofast` | 0.2347 ± 0.0002 | 0.2348 ± 0.0000 |
| icc | `O0` | 0.3343 ± 0.0002 | 0.3345 ± 0.0003 |
| icc | `O2` | 0.2341 ± 0.0003 | 0.2338 ± 0.0002 |
| icc | `O3` | 0.2338 ± 0.0001 | 0.2337 ± 0.0001 |
| icc | `Ofast` | 0.2336 ± 0.0001 | 0.2336 ± 0.0001 |
| icx | `O0` | 0.3302 ± 0.0004 | 0.3297 ± 0.0001 |
| icx | `O2` | 0.3862 ± 0.0012 | 0.3861 ± 0.0016 |
| icx | `O3` | 0.2347 ± 0.0001 | 0.2347 ± 0.0000 |
| icx | `Ofast` | 0.2413 ± 0.0003 | 0.2415 ± 0.0001 |

The solve is very small compared with `X^T X`, so the two solvers have almost identical total times. The main difference here is between `O0` and the optimized builds.

### Configuration 2 — N = 50,000, p = 300

| Compiler | Opt. | Gaussian (s) | Gauss-Jordan (s) |
|---|---|---:|---:|
| gcc | `O0` | 29.857 ± 0.069 | 29.918 ± 0.015 |
| gcc | `O2` | 20.537 ± 0.003 | 20.542 ± 0.001 |
| gcc | `O3` | 20.538 ± 0.011 | 20.533 ± 0.003 |
| gcc | `Ofast` | 20.264 ± 0.002 | 20.261 ± 0.005 |
| icc | `O0` | 29.955 ± 0.050 | 29.922 ± 0.044 |
| icc | `O2` | 20.494 ± 0.006 | 20.493 ± 0.008 |
| icc | `O3` | 20.472 ± 0.011 | 20.479 ± 0.017 |
| icc | `Ofast` | 20.453 ± 0.006 | 20.452 ± 0.006 |
| icx | `O0` | 29.969 ± 0.022 | 29.946 ± 0.051 |
| icx | `O2` | 29.356 ± 8.415 | 20.176 ± 0.006 |
| icx | `O3` | 20.485 ± 0.417 | 21.156 ± 0.074 |
| icx | `Ofast` | 20.333 ± 0.004 | 20.331 ± 0.006 |

This configuration is also dominated by `X^T X`. For ICC `O2`, for example, `X^T X` takes about 20.45 s while the Gaussian solve takes about 0.0025 s.

The ICX `O2` Gaussian runs were much less stable than the other measurements, so this case was checked again separately.

### Configuration 3 — N = 2,000, p = 2,000

| Compiler | Opt. | Gaussian (s) | Gauss-Jordan (s) |
|---|---|---:|---:|
| gcc | `O0` | 41.810 ± 0.154 | 46.413 ± 0.158 |
| gcc | `O2` | 15.674 ± 0.051 | 16.659 ± 0.033 |
| gcc | `O3` | 15.268 ± 0.060 | 15.931 ± 0.048 |
| gcc | `Ofast` | 15.747 ± 0.019 | 16.380 ± 0.029 |
| icc | `O0` | 41.484 ± 0.088 | 46.048 ± 0.148 |
| icc | `O2` | 14.788 ± 0.018 | 15.331 ± 0.019 |
| icc | `O3` | 14.838 ± 0.025 | 15.373 ± 0.012 |
| icc | `Ofast` | 14.827 ± 0.009 | 15.381 ± 0.010 |
| icx | `O0` | 43.026 ± 6.936 | 67.247 ± 0.832 |
| icx | `O2` | 17.876 ± 0.016 | 18.522 ± 0.136 |
| icx | `O3` | 21.962 ± 0.115 | 22.554 ± 0.137 |
| icx | `Ofast` | 21.807 ± 0.099 | 22.572 ± 0.221 |

With `p = 2000`, the solve is no longer negligible. For ICC `O2`, Gaussian takes about 0.95 s in the solver and Gauss-Jordan about 1.50 s. Gaussian is therefore cheaper for this configuration.

The best Gaussian total measured here is ICC `O2` at about 14.79 s. GCC `O3` is also slightly faster than GCC `Ofast`, so the most aggressive optimization level is not always the fastest one.

## ICX control run

Two cases from the original benchmark showed unusually large variations:

- ICX `O0`, configuration 3;
- ICX `O2`, configuration 2.

They were repeated in a separate job with 5 runs for each solver:

| Case | Gaussian (s) | Gauss-Jordan (s) |
|---|---:|---:|
| ICX `O0`, 2,000 x 2,000 | 43.035 ± 0.149 | 47.231 ± 0.239 |
| ICX `O2`, 50,000 x 300 | 22.060 ± 0.287 | 22.051 ± 0.607 |

The second run was much more stable. The original 360 measurements were not replaced; they stay in the main tables and in `benchmark_raw.csv`. The extra measurements are stored separately in `results/rerun_icx.csv`.

## Build and run

Example with GCC `O2`:

```bash
module load cesga/2020
make clean
make CC=gcc OPT=O2
```

Run one case:

```bash
./linreg 20000 50 42 0.5 gaussian
./linreg 20000 50 42 0.5 gaussjordan
```

Full benchmark:

```bash
sbatch benchmark.slurm
```

Regenerate the summary CSV:

```bash
python3 summarize.py
```

Zero-noise correctness check:

```bash
sbatch correctness.slurm
```

`rerun_icx.slurm` is the small control job used for the two ICX cases above.

## Task 2 — Profiling and optimization

The profiling and optimization work is documented separately in `task2/README.md`.

Task 2 includes progressive kernel optimizations, numerical validation, profiling with perf/gprof/VTune, a compiler flag study, and final benchmarks with GCC, ICC and ICX.
