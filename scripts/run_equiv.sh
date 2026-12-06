#!/bin/bash
# Pin-observable equivalence of the committed RTL to the signed-off post-route
# netlist: uo_out, uio_out, and uio_oe equal from reset through cycle 40.
set -euo pipefail
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
python3 formal/split_nl_bits.py --no-tie \
  src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v \
  formal/nl_bits.v
mkdir -p results/formal
yosys -q -l results/formal/pin_oe_build.log formal/pin_oe_build.ys
yosys -l results/formal/pin_oe_sat40.log formal/pin_oe_sat40.ys
echo EQUIV_DONE
