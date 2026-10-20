#!/bin/bash
# run_bench.sh - timings of linreg, with no profiler.
#
# Same protocol as the Task 1 benchmark: for each compiler, flag set,
# configuration and solver, run ./linreg RUNS times and keep the four
# timings and the two errors printed by the program. Several versions of the
# code can be measured in the same job, with the same flags, to compare them
# on the same node.
#
# Settings (environment variables, all optional):
#   CAMPAIGN   name of the results directory     (default: bench)
#   VERSIONS   "label=source_dir ..."             (default: work=<repository root>)
#   COMPILERS  "gcc icc icx"
#   OPTS       Task 1 levels                      (default: "O0 O2 O3 Ofast")
#   FLAGSETS   "name=flags;name=flags;..."        (replaces OPTS)
#   CONFIGS    "20000x50 50000x300 2000x2000"
#   SOLVERS    "gaussian gaussjordan"
#   RUNS=5 SEED=42 NOISE=0.5
#
# Output, in task2/results/<CAMPAIGN>_<job id>/ (or RESULTS_ROOT/...):
#   raw.csv          one line per run
#   builds.csv       build command of each version, compiler and flag set
#   environment.txt  settings, node, sha256 of this script
#   sources.sha256   sha256 of the sources of each version

set -e

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
. "$ROOT/task2/scripts/common.sh"

CAMPAIGN=${CAMPAIGN:-bench}
JOB_ID=${SLURM_JOB_ID:-local$(date +%Y%m%d%H%M%S)}
OUT_DIR=${RESULTS_ROOT:-$ROOT/task2/results}/${CAMPAIGN}_$JOB_ID
VERSIONS=${VERSIONS:-work=$ROOT}
COMPILERS=${COMPILERS:-gcc icc icx}
FLAGSETS=${FLAGSETS:-$(task1_flagsets ${OPTS:-O0 O2 O3 Ofast})}
CONFIGS=${CONFIGS:-20000x50 50000x300 2000x2000}
SOLVERS=${SOLVERS:-gaussian gaussjordan}
RUNS=${RUNS:-5}
SEED=${SEED:-42}
NOISE=${NOISE:-0.5}

if [ -e "$OUT_DIR" ]; then
  echo "$OUT_DIR already exists." >&2
  exit 1
fi
mkdir -p "$OUT_DIR/build"
RAW=$OUT_DIR/raw.csv

{
  echo "campaign: $CAMPAIGN"
  echo "runs: $RUNS  seed: $SEED  noise_std: $NOISE"
  echo "configs: $CONFIGS"
  echo "solvers: $SOLVERS"
  echo "compilers: $COMPILERS"
  echo "flagsets: $FLAGSETS"
  echo "versions: $VERSIONS"
  echo "runner_sha256: $(sha256sum "$0" | cut -d' ' -f1)"
  describe_environment
} > "$OUT_DIR/environment.txt"

for entry in $VERSIONS; do
  hash_sources "${entry%%=*}" "${entry#*=}" >> "$OUT_DIR/sources.sha256"
done

echo "campaign,version,compiler,flagset,solver,N,p,seed,noise,run,xtx_s,xty_s,solver_s,total_s,max_error,rms_error,host,job_id,timestamp,kernel_sha" > "$RAW"
echo "campaign,version,compiler,flagset,compiler_version,build_command" > "$OUT_DIR/builds.csv"

for compiler in $COMPILERS; do
  load_compiler "$compiler"
  ccver=$($compiler --version | head -n 1)

  IFS=';' read -r -a flagsets <<< "$FLAGSETS"
  for fs in "${flagsets[@]}"; do
    [ -n "$fs" ] || continue
    fsname=${fs%%=*}
    fsflags=${fs#*=}

    # Build every version with the same compiler and flags.
    for entry in $VERSIONS; do
      label=${entry%%=*}
      bin=$OUT_DIR/build/$label/${compiler}_$fsname/linreg
      mkdir -p "$(dirname "$bin")"
      make -C "${entry#*=}" CC=$compiler OPTFLAGS="$fsflags" BIN="$bin" >> "$OUT_DIR/build.log" 2>&1
      echo "$CAMPAIGN,$label,$compiler,$fsname,\"$ccver\",\"$(cat "$bin.flags")\"" >> "$OUT_DIR/builds.csv"
    done

    for cfg in $CONFIGS; do
      N=${cfg%x*}
      p=${cfg#*x}
      for solver in $SOLVERS; do
        for entry in $VERSIONS; do
          label=${entry%%=*}
          bin=$OUT_DIR/build/$label/${compiler}_$fsname/linreg
          khash=$(kernel_hash "${entry#*=}")
          for run in $(seq 1 "$RUNS"); do
            result=$("$bin" "$N" "$p" "$SEED" "$NOISE" "$solver")
            xtx=$(echo "$result" | awk '/^XtX time:/ {print $(NF-1)}')
            xty=$(echo "$result" | awk '/^Xty time:/ {print $(NF-1)}')
            solve=$(echo "$result" | awk '/^Solver time:/ {print $(NF-1)}')
            total=$(echo "$result" | awk '/^Total time:/ {print $(NF-1)}')
            maxerr=$(echo "$result" | awk '/^Max \|beta - beta_true\|:/ {print $NF}')
            rmserr=$(echo "$result" | awk '/^RMS \|beta - beta_true\|:/ {print $NF}')
            echo "$CAMPAIGN,$label,$compiler,$fsname,$solver,$N,$p,$SEED,$NOISE,$run,$xtx,$xty,$solve,$total,$maxerr,$rmserr,$(hostname),$JOB_ID,$(date +%Y-%m-%dT%H:%M:%S),$khash" >> "$RAW"
            echo "$label $compiler $fsname $solver ${N}x${p} run $run: ${total}s"
          done
        done
      done
    done
  done
done

rm -rf "$OUT_DIR/build"
echo "Results written to $OUT_DIR"
