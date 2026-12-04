#!/bin/bash
# Wait until the 3x2 agent's LibreLane container exits, then run this sign-off.
set -u
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
attempt=0
while true; do
  while docker ps -q --filter ancestor=ghcr.io/librelane/librelane:3.0.14 | grep -q .; do
    echo "WAITING $(date -Iseconds)"
    docker ps --filter ancestor=ghcr.io/librelane/librelane:3.0.14 --format '{{.ID}} {{.Status}} {{.RunningFor}}'
    sleep 30
  done
  echo "CONTAINER_FREE $(date -Iseconds) attempt=$attempt"
  set +e
  bash scripts/pnr_4x2.sh
  ec=$?
  set -e
  echo "PNREXIT $ec $(date -Iseconds)"
  if [ "$ec" -eq 0 ]; then
    exit 0
  fi
  if [ "$ec" -eq 137 ]; then
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 2 ]; then
      echo "OOM_GIVE_UP"
      exit 137
    fi
    echo "OOM_RETRY jobs=2"
    export JOBS=2
    sleep 20
    continue
  fi
  # Another agent took the container between the check and the launch.
  if docker ps -q --filter ancestor=ghcr.io/librelane/librelane:3.0.14 | grep -q .; then
    continue
  fi
  exit "$ec"
done
