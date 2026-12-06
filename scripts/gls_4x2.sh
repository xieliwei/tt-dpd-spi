#!/bin/bash
# Cocotb GLS of the sign-off netlist. PDK models are compiled -DFUNCTIONAL.
set -u
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
source "$HOME/tt-venv/bin/activate"
export PATH="$HOME/.local/bin:$PATH"
VDIR="/home/xieliwei/.ciel/ciel/gf180mcu/versions/54435919abffb937387ec956209f9cf5fd2dfbee/gf180mcuD/libs.ref/gf180mcu_fd_sc_mcu7t5v0/verilog"
NL="/mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2/src/runs/signoff_place20/final/nl/tt_um_xieliwei_microdpd.nl.v"
if [ ! -f "$NL" ]; then
  echo "MISSING $NL"
  exit 1
fi
cd test
make clean >/dev/null
make -B \
  VERILOG_SOURCES="${VDIR}/primitives.v ${VDIR}/gf180mcu_fd_sc_mcu7t5v0.v ${NL} tb.v" \
  COMPILE_ARGS="-DFUNCTIONAL -DSIM -DUNIT_DELAY=#1"
ec=$?
echo "GLS_EXIT $ec"
exit $ec
