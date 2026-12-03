#!/bin/bash
# 4x2 backup sign-off. One LibreLane 3.0.14 container, router threads 4.
set -euo pipefail
if docker ps -q --filter ancestor=ghcr.io/librelane/librelane:3.0.14 | grep -q .; then
  echo CONTAINER_ALREADY
  docker ps --filter ancestor=ghcr.io/librelane/librelane:3.0.14
  exit 1
fi
source "$HOME/tt-venv/bin/activate"
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
JOBS="${JOBS:-4}"
exec python3 -m librelane --dockerized --pdk gf180mcuD \
  --run-tag signoff_place20 --overwrite --jobs "$JOBS" --hide-progress-bar \
  src/config.json
