#!/bin/bash
# Re-STA the place20 layout at 27 ns. Does not start if a LibreLane container is up.
set -u
if docker ps -q --filter ancestor=ghcr.io/librelane/librelane:3.0.14 | grep -q .; then
  echo CONTAINER_ALREADY
  exit 1
fi
cd /mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
root=/mnt/c/Users/LihWei/Projects/tt-dpd-spi-4x2
out=results/formal/sta_27ns.txt
mkdir -p results/formal
: > "$out"
run_one() {
  local corner="$1" rc="$2" lib="$3"
  echo "RUN $corner" | tee -a "$out"
  docker run --rm --entrypoint openroad \
    -v "$root:$root" \
    -v /home/xieliwei/.ciel:/home/xieliwei/.ciel \
    -e CORNER="$corner" -e RC="$rc" -e LIB="$lib" -e PERIOD=27 \
    ghcr.io/librelane/librelane:3.0.14 \
    -exit "$root/scripts/sta_one.tcl" >> "$out" 2>&1
  echo "RUN_EXIT $corner $?" | tee -a "$out"
}
run_one nom_tt_025C_3v30 nom tt
run_one nom_ss_125C_3v00 nom ss
run_one nom_ff_n40C_3v60 nom ff
run_one min_tt_025C_3v30 min tt
run_one min_ss_125C_3v00 min ss
run_one min_ff_n40C_3v60 min ff
run_one max_tt_025C_3v30 max tt
run_one max_ss_125C_3v00 max ss
run_one max_ff_n40C_3v60 max ff
echo STA_ALL_DONE | tee -a "$out"
