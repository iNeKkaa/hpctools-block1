#!/bin/bash
#SBATCH -J t2_check
#SBATCH -n 1
#SBATCH -c 1
#SBATCH -C ilk
#SBATCH --mem=2G
#SBATCH -t 03:00:00
#SBATCH -o task2/logs/%x_%j.out

# Task 2 correctness job: GCC, ICC and ICX, both solvers, the three
# configurations, with and without noise. Submit from the repository root:
#
#   sbatch task2/slurm/correctness.slurm
#   sbatch --export=ALL,OPTS="O2 O3" task2/slurm/correctness.slurm
#   sbatch --export=ALL,COMPILERS=gcc,OPTS=O2,CONFIGS=2000x2000 task2/slurm/correctness.slurm
#
# All the settings of task2/scripts/run_correctness.sh can be passed the
# same way. The job fails if a kernel unit test fails.

set -e
cd "$SLURM_SUBMIT_DIR"

bash task2/scripts/run_correctness.sh
