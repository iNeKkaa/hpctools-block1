#!/bin/bash
#SBATCH -J linreg_check
#SBATCH -n 1
#SBATCH -c 1
#SBATCH --mem=512M
#SBATCH -t 00:30:00
#SBATCH -o results/correctness_%j.out

set -e
cd "$SLURM_SUBMIT_DIR"

module load cesga/2020

make clean >/dev/null
make CC=gcc OPT=O2 >/dev/null

echo "Config 1 - N=20000, p=50"
./linreg 20000 50 42 0 gaussian
./linreg 20000 50 42 0 gaussjordan

echo
echo "Config 2 - N=50000, p=300"
./linreg 50000 300 42 0 gaussian
./linreg 50000 300 42 0 gaussjordan

echo
echo "Config 3 - N=2000, p=2000"
./linreg 2000 2000 42 0 gaussian
./linreg 2000 2000 42 0 gaussjordan
