#!/bin/bash
#SBATCH -J t2_profile
#SBATCH -n 1
#SBATCH -c 1
#SBATCH -C ilk
#SBATCH --mem=4G
#SBATCH -t 03:00:00
#SBATCH -o task2/logs/%x_%j.out

# Profile of the current code with GCC, ICC and ICX (perf, gprof, VTune and
# vectorization reports), one task2/results/profile_<compiler>_<job>
# directory per compiler. Submit from the repository root:
#
#   sbatch task2/slurm/profile.slurm
#
# To profile an older version, run the job from a checkout of its commit.

cd "$SLURM_SUBMIT_DIR"

for cc in gcc icc icx; do
  bash task2/scripts/run_profile.sh $cc
done
