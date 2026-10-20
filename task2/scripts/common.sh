# common.sh - functions used by run_bench.sh and run_correctness.sh
# (sourced, not executed).

# Same modules as in Task 1: cesga/2020, plus intel for icc and icx.
load_compiler() {
  module load cesga/2020
  module unload intel > /dev/null 2>&1 || true
  if [ "$1" != gcc ]; then
    module load intel
  fi
}

# Task 1 flag sets for OPT=O0/O2/O3/Ofast, as "name=flags;name=flags;".
task1_flagsets() {
  local out=""
  for opt in "$@"; do
    if [ "$opt" = O0 ]; then
      out+="O0=-O0;"
    else
      out+="$opt=-$opt -march=native;"
    fi
  done
  echo "$out"
}

# Node and job, for environment.txt.
describe_environment() {
  echo "date: $(date)"
  echo "host: $(hostname)"
  echo "slurm_job_id: ${SLURM_JOB_ID:-none}"
  echo "slurm_job_nodelist: ${SLURM_JOB_NODELIST:-none}"
  echo "--- lscpu ---"
  lscpu
}

# sha256 of the sources of one version: "label  hash  file" lines.
hash_sources() {
  (cd "$2" && sha256sum Makefile *.c *.h) | sed "s|^|$1  |"
}

# Short hash of the kernel files of a source tree.
kernel_hash() {
  (cd "$1" && cat gemm.c gemv.c gaussian.c gauss_jordan.c | sha256sum | cut -c1-12)
}
