#!/bin/bash
# run_correctness.sh - checks that the optimized code gives the right results,
# with the three compilers and the Task 1 optimization levels.
#
# For each compiler and flag set:
#   1. task2/tests/test_kernels (compute_XtX and compute_Xty against the
#      Task 1 loops);
#   2. linreg on the three configurations with both solvers;
#   3. check_numeric on the three configurations (XtX, Xty and beta against
#      the Task 1 functions, error against beta_true, residual).
#
# Settings (environment variables, all optional):
#   CAMPAIGN   (default: correctness)
#   VERSIONS   "label=source_dir ..."     (default: work=<repository root>)
#   COMPILERS  "gcc icc icx"
#   OPTS       (default: "O0 O2 O3 Ofast")   FLAGSETS replaces OPTS
#   CONFIGS    "20000x50 50000x300 2000x2000"
#   NOISES     (default: "0 0.5")   SEED=42
#
# Output, in task2/results/<CAMPAIGN>_<job id>/ (or RESULTS_ROOT/...):
#   unit_tests.csv, linreg_output.csv, numeric.csv, logs/, environment.txt,
#   sources.sha256. Exit status 1 if a unit test failed.

set -e

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
. "$ROOT/task2/scripts/common.sh"

CAMPAIGN=${CAMPAIGN:-correctness}
JOB_ID=${SLURM_JOB_ID:-local$(date +%Y%m%d%H%M%S)}
OUT_DIR=${RESULTS_ROOT:-$ROOT/task2/results}/${CAMPAIGN}_$JOB_ID
VERSIONS=${VERSIONS:-work=$ROOT}
COMPILERS=${COMPILERS:-gcc icc icx}
FLAGSETS=${FLAGSETS:-$(task1_flagsets ${OPTS:-O0 O2 O3 Ofast})}
CONFIGS=${CONFIGS:-20000x50 50000x300 2000x2000}
NOISES=${NOISES:-0 0.5}
SEED=${SEED:-42}

if [ -e "$OUT_DIR" ]; then
  echo "$OUT_DIR already exists." >&2
  exit 1
fi
mkdir -p "$OUT_DIR/build" "$OUT_DIR/logs"

{
  echo "campaign: $CAMPAIGN"
  echo "seed: $SEED  noises: $NOISES"
  echo "configs: $CONFIGS"
  echo "compilers: $COMPILERS"
  echo "flagsets: $FLAGSETS"
  echo "versions: $VERSIONS"
  echo "runner_sha256: $(sha256sum "$0" | cut -d' ' -f1)"
  describe_environment
} > "$OUT_DIR/environment.txt"

for entry in $VERSIONS; do
  hash_sources "${entry%%=*}" "${entry#*=}" >> "$OUT_DIR/sources.sha256"
done

UNIT=$OUT_DIR/unit_tests.csv
NUM=$OUT_DIR/numeric.csv
LINREG=$OUT_DIR/linreg_output.csv
echo "campaign,version,compiler,flagset,checks,failed,status,kernel_sha,host,job_id" > "$UNIT"
echo "campaign,version,compiler,flagset,N,p,seed,noise,solver,xtx_rel_diff,xtx_rel_asym,xty_rel_diff,beta_max_diff_ref,beta_rel_diff_ref,max_error,rms_error,max_error_ref,rel_residual,rel_residual_ref,kernel_sha,host,job_id" > "$NUM"
echo "campaign,version,compiler,flagset,N,p,seed,noise,solver,max_error,rms_error,kernel_sha,host,job_id" > "$LINREG"

failures=0
for compiler in $COMPILERS; do
  load_compiler "$compiler"

  IFS=';' read -r -a flagsets <<< "$FLAGSETS"
  for fs in "${flagsets[@]}"; do
    [ -n "$fs" ] || continue
    fsname=${fs%%=*}
    fsflags=${fs#*=}

    for entry in $VERSIONS; do
      label=${entry%%=*}
      src=${entry#*=}
      bdir=$OUT_DIR/build/$label/${compiler}_$fsname
      log=$OUT_DIR/logs/${label}_${compiler}_$fsname.log
      tag="$CAMPAIGN,$label,$compiler,$fsname"
      tail="$(kernel_hash "$src"),$(hostname),$JOB_ID"
      mkdir -p "$bdir"
      make -C "$src" CC=$compiler OPTFLAGS="$fsflags" \
        BIN="$bdir/linreg" TEST_BIN="$bdir/test_kernels" CHECK_BIN="$bdir/check_numeric" \
        "$bdir/linreg" "$bdir/test_kernels" "$bdir/check_numeric" >> "$OUT_DIR/build.log" 2>&1

      # 1. Unit tests of the kernels.
      if "$bdir/test_kernels" > "$log" 2>&1; then
        status=PASS
      else
        status=FAIL
        failures=$((failures + 1))
      fi
      counts=$(awk '/ checks, / {print $1 "," $3}' "$log")
      echo "$tag,$counts,$status,$tail" >> "$UNIT"
      echo "$label $compiler $fsname unit tests: $status ($counts)"

      for noise in $NOISES; do
        for cfg in $CONFIGS; do
          N=${cfg%x*}
          p=${cfg#*x}

          # 2. The program itself.
          for solver in gaussian gaussjordan; do
            result=$("$bdir/linreg" "$N" "$p" "$SEED" "$noise" "$solver")
            echo "$result" >> "$log"
            maxerr=$(echo "$result" | awk '/^Max \|beta - beta_true\|:/ {print $NF}')
            rmserr=$(echo "$result" | awk '/^RMS \|beta - beta_true\|:/ {print $NF}')
            echo "$tag,$N,$p,$SEED,$noise,$solver,$maxerr,$rmserr,$tail" >> "$LINREG"
          done

          # 3. Comparison with the Task 1 functions.
          result=$("$bdir/check_numeric" "$N" "$p" "$SEED" "$noise")
          echo "$result" >> "$log"
          echo "$result" | awk -v tag="$tag" -v tail="$tail" \
            '/^CSV,/ { sub(/^CSV,/, ""); print tag "," $0 "," tail }' >> "$NUM"
        done
      done
    done
  done
done

rm -rf "$OUT_DIR/build"
echo "unit test failures: $failures" | tee -a "$OUT_DIR/environment.txt"
echo "Results written to $OUT_DIR"
[ "$failures" -eq 0 ]
