#!/bin/bash
set -u
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
mkdir -p results/formal
for name in byp sat two; do
  echo "SAT_START $name $(date -Is)"
  yosys -l "results/formal/${name}.log" -s "formal/prove_${name}_s12.ys"
  echo "SAT_EXIT $name $?"
done
echo SAT_DONE
