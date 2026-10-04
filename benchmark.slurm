#!/bin/bash
#SBATCH -J linreg_bench
#SBATCH -n 1
#SBATCH -c 1
#SBATCH --mem=512M
#SBATCH -t 12:00:00
#SBATCH -o results/slurm_%j.out

# Sequential benchmark for the three configurations from the assignment.
# Default: 5 repetitions.

set -e
cd "$SLURM_SUBMIT_DIR"
mkdir -p results

module load cesga/2020

RUNS=${RUNS:-5}
SEED=${SEED:-42}
NOISE=${NOISE:-0.5}
OUT=results/benchmark_raw.csv

{
  echo "date: $(date)"
  echo "host: $(hostname)"
  echo "slurm_job_id: ${SLURM_JOB_ID:-unknown}"
  echo "runs: $RUNS"
} > results/environment.txt

echo "compiler,opt,solver,N,p,run,xtx_s,xty_s,solver_s,total_s,max_error,rms_error" > "$OUT"

load_compiler() {
  module unload intel >/dev/null 2>&1 || true
  case "$1" in
    gcc) CC=gcc ;;
    icc) module load intel >/dev/null 2>&1; CC=icc ;;
    icx) module load intel >/dev/null 2>&1; CC=icx ;;
  esac
}

for compiler in gcc icc icx; do
  load_compiler "$compiler"

  for opt in O0 O2 O3 Ofast; do
    make clean >/dev/null
    make CC="$CC" OPT="$opt" >/dev/null

    for cfg in 20000x50 50000x300 2000x2000; do
      N=${cfg%x*}
      p=${cfg#*x}

      for solver in gaussian gaussjordan; do
        for run in $(seq 1 "$RUNS"); do
          result=$(./linreg "$N" "$p" "$SEED" "$NOISE" "$solver")

          xtx=$(printf '%s\n' "$result" | awk '/^XtX time:/ {print $(NF-1)}')
          xty=$(printf '%s\n' "$result" | awk '/^Xty time:/ {print $(NF-1)}')
          solve=$(printf '%s\n' "$result" | awk '/^Solver time:/ {print $(NF-1)}')
          total=$(printf '%s\n' "$result" | awk '/^Total time:/ {print $(NF-1)}')
          maxerr=$(printf '%s\n' "$result" | awk '/^Max \|beta - beta_true\|:/ {print $NF}')
          rmserr=$(printf '%s\n' "$result" | awk '/^RMS \|beta - beta_true\|:/ {print $NF}')

          echo "$compiler,$opt,$solver,$N,$p,$run,$xtx,$xty,$solve,$total,$maxerr,$rmserr" >> "$OUT"
          echo "$compiler $opt $solver ${N}x${p} run $run: ${total}s"
        done
      done
    done
  done
done

python3 summarize.py
