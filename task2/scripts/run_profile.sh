#!/bin/bash
# run_profile.sh - profile linreg with the tools of the course, for one
# compiler, on the three configurations (Gaussian solver).
#
# Usage, from the repository root, on a compute node (see profile.slurm):
#   bash task2/scripts/run_profile.sh gcc
#   bash task2/scripts/run_profile.sh icc "-O3 -march=native -qopt-zmm-usage=high"
#
# The second argument is the optimization flags (default: -O3 -march=native).
# The outputs of the tools are kept as they are, in
# task2/results/profile_<compiler>_<job id>/:
#   vec_gemm.txt, vec_gemv.txt   vectorization report of the compiler
#   <N>x<p>/perf_stat.csv        cycles, instructions, L1 and LLC loads/misses
#                                (perf stat -x, : value,unit,event,...)
#   <N>x<p>/perf_topdown.txt     top-down analysis
#   <N>x<p>/perf_report.txt      perf record: share of the cycles per function
#   <N>x<p>/perf_annotate.txt    perf annotate of compute_XtX
#   <N>x<p>/gprof.txt            gprof flat profile and call graph
#   <N>x<p>/vtune_hotspots.csv   VTune hotspots, CPU time per function
# These runs are slowed down by the tools: the timings of the report come
# from run_bench.sh, never from here.

CC=${1:?usage: run_profile.sh gcc|icc|icx [flags]}
FLAGS=${2:--O3 -march=native}
OUT=task2/results/profile_${CC}_${SLURM_JOB_ID:-local}

if [ -e "$OUT" ]; then
  echo "$OUT already exists." >&2
  exit 1
fi
mkdir -p "$OUT"

module load cesga/2020
if [ "$CC" != gcc ]; then
  module load intel
fi

# What was profiled, and where.
{
  echo "compiler: $CC $($CC --version | head -n 1)"
  echo "flags: $FLAGS"
  echo "node: $(hostname) ${SLURM_JOB_NODELIST:-}"
  echo "commit: $(git rev-parse HEAD 2>/dev/null)"
  echo "date: $(date)"
} > "$OUT/info.txt"

# Three builds: as for the benchmark, with -g (perf, VTune), with -g -pg (gprof).
make CC=$CC OPTFLAGS="$FLAGS" BIN=$OUT/linreg > "$OUT/build.txt" 2>&1
make CC=$CC OPTFLAGS="$FLAGS" DEBUG=1 BIN=$OUT/linreg_g >> "$OUT/build.txt" 2>&1
make CC=$CC OPTFLAGS="$FLAGS" DEBUG=1 GPROF=1 BIN=$OUT/linreg_pg >> "$OUT/build.txt" 2>&1

# Vectorization report of the two kernels.
case $CC in
  gcc) REPORT="-fopt-info-vec-all" ;;
  icc) REPORT="-qopt-report=5 -qopt-report-phase=vec -qopt-report-file=stderr" ;;
  icx) REPORT="-Rpass=loop-vectorize -Rpass-missed=loop-vectorize -Rpass-analysis=loop-vectorize" ;;
esac
for f in gemm gemv; do
  $CC -std=c11 -D_DEFAULT_SOURCE $FLAGS $REPORT -c $f.c -o $OUT/$f.o > $OUT/vec_$f.txt 2>&1
  rm -f $OUT/$f.o
done

for cfg in "20000 50" "50000 300" "2000 2000"; do
  set -- $cfg
  D=$OUT/${1}x${2}
  ARGS="$1 $2 42 0.5 gaussian"
  mkdir -p $D
  echo "profiling $CC $1 x $2"

  perf stat -e cycles:u,instructions:u,L1-dcache-loads:u,L1-dcache-load-misses:u,LLC-loads:u,LLC-load-misses:u \
    -x, -o $D/perf_stat.csv $OUT/linreg $ARGS > $D/linreg.txt
  perf stat --topdown $OUT/linreg $ARGS > /dev/null 2> $D/perf_topdown.txt

  perf record -q -e cycles:u -o $D/perf.data $OUT/linreg_g $ARGS > /dev/null
  perf report -i $D/perf.data --stdio --sort symbol > $D/perf_report.txt 2> /dev/null
  perf annotate -i $D/perf.data --stdio -s compute_XtX > $D/perf_annotate.txt 2> /dev/null
  rm -f $D/perf.data

  (cd $D && ../linreg_pg $ARGS > /dev/null && gprof -b ../linreg_pg gmon.out > gprof.txt)
  rm -f $D/gmon.out

  module load vtune
  vtune -collect hotspots -knob sampling-mode=hw -result-dir $D/vtune \
    -- $OUT/linreg_g $ARGS > /dev/null 2>&1
  vtune -report hotspots -result-dir $D/vtune -format csv -csv-delimiter comma \
    -report-output $D/vtune_hotspots.csv > /dev/null 2>&1
  rm -rf $D/vtune
  module unload vtune
done

rm -f $OUT/linreg $OUT/linreg_g $OUT/linreg_pg $OUT/*.flags
echo "Results written to $OUT"
