#!/bin/bash
set -euo pipefail
source "$HOME/tt-venv/bin/activate"
# ciel / volare keep the active PDK here when PDK_ROOT is unset.
if [ -z "${PDK_ROOT:-}" ]; then
  if [ -d "$HOME/.ciel/ciel/gf180mcu/versions" ]; then
    PDK_ROOT=$(find "$HOME/.ciel/ciel/gf180mcu/versions" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1)
    export PDK_ROOT
  fi
fi
echo "PDK_ROOT=$PDK_ROOT"
test -f "$PDK_ROOT/gf180mcuD/libs.ref/gf180mcu_fd_sc_mcu7t5v0/verilog/primitives.v"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2/test
make clean
make -j4
python -m cocotb_tools.check_results results.xml
echo RTL_DONE
cp -f ../src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v gate_level_netlist.v
make clean
make -j4 GATES=yes
python -m cocotb_tools.check_results results.xml
echo GLS_DONE
