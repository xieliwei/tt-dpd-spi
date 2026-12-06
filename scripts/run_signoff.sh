#!/bin/bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-3x2
if docker ps -q --filter ancestor=ghcr.io/librelane/librelane:3.0.14 | grep -q .; then
  echo CONTAINER_ALREADY
  docker ps
  exit 1
fi
echo FLOW_START $(date -Is)
python3 -m librelane --dockerized --pdk gf180mcuD \
  --run-tag signoff_3x2d --overwrite --jobs 4 --hide-progress-bar \
  src/config.json
echo FLOW_EXIT $?
echo FLOW_DONE $(date -Is)
