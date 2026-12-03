#!/bin/bash
# RTL checks for the 4x2 backup. Does not start LibreLane.
set -u
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
source "$HOME/tt-venv/bin/activate"
export PATH="$HOME/.local/bin:$PATH"

echo "=== verilator ==="
verilator --lint-only -Wall -Wno-DECLFILENAME -sv \
  src/project.v src/dpd_s12.v src/add12.v src/gain12.v
echo VERILATOR_OK

echo "=== cocotb ==="
cd test
make clean >/dev/null
make
echo COCOTB_OK
cd ..

echo "=== formal sim ==="
src="src/project.v src/dpd_s12.v src/add12.v src/gain12.v"
iverilog -g2012 -o /tmp/fb4.vvp $src formal/f_bypass.v formal/fb_tb.v
vvp /tmp/fb4.vvp > /tmp/fb4.out
cat /tmp/fb4.out
if grep -q ERROR /tmp/fb4.out; then
  echo BYP_SIM_FAIL
  exit 1
fi
echo BYP_SIM_OK

echo "=== formal sat bypass ==="
yosys -q -s formal/prove_byp_s12.ys
echo BYP_SAT_OK
echo "=== formal sat saturation ==="
yosys -q -s formal/prove_sat_s12.ys
echo SAT_SAT_OK
echo "=== formal sat two coeff sets ==="
yosys -q -s formal/prove_two_s12.ys
echo TWO_SAT_OK
