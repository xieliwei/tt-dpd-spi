#!/bin/bash
# Equivalence of the 4x2 RTL to the post-route netlist.
# Flop Q is a behavioral reg in results/formal/gf180_functional.v, not 1'bx.
set -u
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
nl=src/runs/signoff_place20/final/nl/tt_um_xieliwei_microdpd.nl.v
log=results/formal/equiv_4x2.log
if [ ! -f "$nl" ]; then
  echo "MISSING $nl"
  exit 1
fi
yosys -l "$log" -s scripts/equiv_4x2.ys
ec=$?
echo "EQUIV_EXIT $ec" | tee -a "$log"
exit $ec
