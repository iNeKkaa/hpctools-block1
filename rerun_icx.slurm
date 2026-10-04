#!/bin/bash
#SBATCH -J rerun_icx
#SBATCH -n 1
#SBATCH -c 1
#SBATCH --mem=512M
#SBATCH -t 01:00:00
#SBATCH -o results/rerun_icx_%j.out

set -e
cd "$SLURM_SUBMIT_DIR"

module load cesga/2020
module load intel

OUT=results/rerun_icx.csv

echo "compiler,opt,solver,N,p,run,xtx_s,xty_s,solver_s,total_s,max_error,rms_error" > "$OUT"

run_case() {
    opt=$1
    N=$2
    p=$3
    solver=$4

    make clean >/dev/null
    make CC=icx OPT="$opt" >/dev/null

    for run in $(seq 1 5); do
        result=$(./linreg "$N" "$p" 42 0.5 "$solver")

        xtx=$(printf '%s\n' "$result" | awk '/^XtX time:/ {print $(NF-1)}')
        xty=$(printf '%s\n' "$result" | awk '/^Xty time:/ {print $(NF-1)}')
        solve=$(printf '%s\n' "$result" | awk '/^Solver time:/ {print $(NF-1)}')
        total=$(printf '%s\n' "$result" | awk '/^Total time:/ {print $(NF-1)}')
        maxerr=$(printf '%s\n' "$result" | awk '/^Max \|beta - beta_true\|:/ {print $NF}')
        rmserr=$(printf '%s\n' "$result" | awk '/^RMS \|beta - beta_true\|:/ {print $NF}')

        echo "icx,$opt,$solver,$N,$p,$run,$xtx,$xty,$solve,$total,$maxerr,$rmserr" >> "$OUT"
        echo "icx $opt $solver ${N}x${p} run $run: ${total}s"
    done
}

run_case O0 2000 2000 gaussian
run_case O0 2000 2000 gaussjordan

run_case O2 50000 300 gaussian
run_case O2 50000 300 gaussjordan

echo "Results written to $OUT"

