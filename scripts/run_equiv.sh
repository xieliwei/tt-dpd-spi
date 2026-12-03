#!/bin/bash
set -euo pipefail
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
python3 formal/split_nl_bits.py --no-tie \
  src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v \
  formal/nl_bits.v
mkdir -p results/formal
echo EQUIV_START $(date -Is)
# Bound the induct. A non-zero status is the result, not a script bug.
set +e
timeout 30m yosys -q -l results/formal/equiv_signoff.log formal/equiv_signoff.ys
echo EQUIV_EXIT $?
set -e
echo EQUIV_DONE $(date -Is)
