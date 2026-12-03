#!/bin/bash
set -u
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
python3 formal/split_nl_bits.py --no-tie \
  src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v \
  formal/nl_bits.v
mkdir -p results/formal
run_one() {
  name=$1
  ys=$2
  echo CLOUD_START "$name" $(date -Is)
  set +e
  timeout 20m yosys -q -l "results/formal/equiv_${name}.log" "$ys"
  echo CLOUD_EXIT "$name" $?
  set -e
}
run_one addlo formal/equiv_cloud_addlo.ys
run_one yrnd formal/equiv_cloud_yrnd.ys
run_one poly formal/equiv_cloud_poly.ys
echo CLOUDS_DONE $(date -Is)
