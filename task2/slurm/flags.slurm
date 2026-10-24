#!/bin/bash
#SBATCH -J t2_flags
#SBATCH -n 1
#SBATCH -c 1
#SBATCH -C ilk
#SBATCH --mem=2G
#SBATCH -t 03:00:00
#SBATCH -o task2/logs/%x_%j.out

# Compiler flag study.
#
# For one compiler and every flag set of task2/flags/<compiler>.flags:
#   1. benchmark, no profiler, same protocol as the other campaigns;
#   2. numerical check of the kernels with the same flags (unit tests and
#      comparison with the Task 1 loops built with the same flags).
# The vectorization report of one flag set is given by run_profile.sh:
#   bash task2/scripts/run_profile.sh icc "<flags>"
# The code is the same for all the flag sets, so the differences are due to
# the compiler options only. Submit from the repository root:
#
#   sbatch --export=ALL,COMPILER=gcc task2/slurm/flags.slurm
#
# A flag set that the compiler rejects is reported and skipped.

set -e
cd "$SLURM_SUBMIT_DIR"

COMPILER=${COMPILER:?set COMPILER to gcc, icc or icx}
FLAGS_FILE=${FLAGS_FILE:-task2/flags/$COMPILER.flags}
CAMPAIGN=${CAMPAIGN:-flags_$COMPILER}

if [ ! -s "$FLAGS_FILE" ]; then
  echo "Flag set file $FLAGS_FILE not found." >&2
  exit 1
fi
FLAGSETS=$(grep -v -E '^[[:space:]]*(#|$)' "$FLAGS_FILE" | tr '\n' ';')
export FLAGSETS
export COMPILERS=$COMPILER

# PARTS selects what is run: the timings need a quiet node, the checks do
# not, so they can be sent to different jobs.
PARTS=${PARTS:-bench check}

case " $PARTS " in *" bench "*)
  CAMPAIGN=${CAMPAIGN}_bench bash task2/scripts/run_bench.sh ;;
esac
case " $PARTS " in *" check "*)
  CAMPAIGN=${CAMPAIGN}_check bash task2/scripts/run_correctness.sh || echo "CORRECTNESS: some unit tests failed, see unit_tests.csv" ;;
esac
