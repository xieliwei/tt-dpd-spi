"""Decide whether seq 20 may start inside the same Yosys process.

start: record the wall clock.
check: exit 0 only when seq 8 finished in under 10 minutes, so at least
10 minutes of the 20 minute bound remain. Exit 1 otherwise. Yosys
stops the script on a non-zero exec, which skips seq 20.
"""
import sys
import time
from pathlib import Path

stamp = Path("results/formal/pin_seq_t0.txt")

if sys.argv[1] == "start":
    stamp.parent.mkdir(parents=True, exist_ok=True)
    stamp.write_text(str(time.time()))
    print("pin_seq_clock start")
elif sys.argv[1] == "check":
    elapsed = time.time() - float(stamp.read_text())
    allow = elapsed < 600
    print(f"seq8_elapsed_s {elapsed:.1f} start_seq20 {int(allow)}")
    sys.exit(0 if allow else 1)
else:
    sys.exit(2)
