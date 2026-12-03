#!/bin/bash
set -u
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
mkdir -p results/formal
echo OUTPUT_START $(date -Is)
set +e
timeout 25m yosys -q -l results/formal/equiv_outputs.log formal/equiv_outputs.ys
echo OUTPUT_EXIT $?
set -e
echo OUTPUT_DONE $(date -Is)
