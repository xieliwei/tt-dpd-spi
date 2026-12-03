"""Insert pin-observability checkers into the equiv RTLIL."""
from pathlib import Path

src = Path(r"C:\Users\LihWei\Projects\tt-dpd-spi-3x2\results\formal\pin_obs_miter.il")
dst = Path(r"C:\Users\LihWei\Projects\tt-dpd-spi-3x2\results\formal\pin_obs_miter_chk.il")
text = src.read_text(encoding="utf-8", errors="replace")
key = "module \\equiv\n"
start = text.find(key)
if start < 0:
    raise SystemExit("equiv module not found")
# Module end is a column-0 "end" after the header.
rest = text[start + len(key):]
# Find line that is exactly end
idx = 0
end_at = None
while True:
    nl = rest.find("\n", idx)
    if nl < 0:
        break
    line = rest[idx:nl]
    if line == "end":
        end_at = start + len(key) + idx
        break
    idx = nl + 1
if end_at is None:
    raise SystemExit("equiv module end not found")

need = [
    "wire width 8 \\uo_out_gold",
    "wire width 8 \\uo_out_gate",
    "wire width 8 \\uio_out_gold",
    "wire width 8 \\uio_out_gate",
    "wire \\u_dpd.lo2_gold",
    "wire \\u_dpd.lo2_gate",
    "wire \\ns_y5_gold",
    "wire \\ns_y5_gate",
]
body = text[start:end_at]
for n in need:
    if n not in body and n.replace("wire \\", "wire width") not in body:
        # lo2 and ns wires may include "width"
        pass
# Explicit presence checks on the raw names
for name in [
    "\\uo_out_gold",
    "\\uo_out_gate",
    "\\uio_out_gold",
    "\\uio_out_gate",
    "\\u_dpd.lo2_gold",
    "\\u_dpd.lo2_gate",
    "\\ns_y5_gold",
    "\\ns_y5_gate",
]:
    if name not in body:
        raise SystemExit(f"missing {name}")

chk = r"""
  wire \lo2_diff
  wire \ns_diff
  wire width 8 \uo_xor
  wire width 8 \uio_xor
  wire \uo_diff
  wire \uio_diff
  wire \pin_diff
  wire \lo2_obs
  wire \ns_obs
  cell $xor $pin_obs_lo2
    parameter \A_SIGNED 0
    parameter \A_WIDTH 1
    parameter \B_SIGNED 0
    parameter \B_WIDTH 1
    parameter \Y_WIDTH 1
    connect \A \u_dpd.lo2_gold [0]
    connect \B \u_dpd.lo2_gate [0]
    connect \Y \lo2_diff
  end
  cell $xor $pin_obs_ns
    parameter \A_SIGNED 0
    parameter \A_WIDTH 1
    parameter \B_SIGNED 0
    parameter \B_WIDTH 1
    parameter \Y_WIDTH 1
    connect \A \ns_y5_gold
    connect \B \ns_y5_gate
    connect \Y \ns_diff
  end
  cell $xor $pin_obs_uo
    parameter \A_SIGNED 0
    parameter \A_WIDTH 8
    parameter \B_SIGNED 0
    parameter \B_WIDTH 8
    parameter \Y_WIDTH 8
    connect \A \uo_out_gold
    connect \B \uo_out_gate
    connect \Y \uo_xor
  end
  cell $xor $pin_obs_uio
    parameter \A_SIGNED 0
    parameter \A_WIDTH 8
    parameter \B_SIGNED 0
    parameter \B_WIDTH 8
    parameter \Y_WIDTH 8
    connect \A \uio_out_gold
    connect \B \uio_out_gate
    connect \Y \uio_xor
  end
  cell $reduce_or $pin_obs_uo_or
    parameter \A_SIGNED 0
    parameter \A_WIDTH 8
    parameter \Y_WIDTH 1
    connect \A \uo_xor
    connect \Y \uo_diff
  end
  cell $reduce_or $pin_obs_uio_or
    parameter \A_SIGNED 0
    parameter \A_WIDTH 8
    parameter \Y_WIDTH 1
    connect \A \uio_xor
    connect \Y \uio_diff
  end
  cell $or $pin_obs_pin
    parameter \A_SIGNED 0
    parameter \A_WIDTH 1
    parameter \B_SIGNED 0
    parameter \B_WIDTH 1
    parameter \Y_WIDTH 1
    connect \A \uo_diff
    connect \B \uio_diff
    connect \Y \pin_diff
  end
  cell $and $pin_obs_lo2_and
    parameter \A_SIGNED 0
    parameter \A_WIDTH 1
    parameter \B_SIGNED 0
    parameter \B_WIDTH 1
    parameter \Y_WIDTH 1
    connect \A \lo2_diff
    connect \B \pin_diff
    connect \Y \lo2_obs
  end
  cell $and $pin_obs_ns_and
    parameter \A_SIGNED 0
    parameter \A_WIDTH 1
    parameter \B_SIGNED 0
    parameter \B_WIDTH 1
    parameter \Y_WIDTH 1
    connect \A \ns_diff
    connect \B \pin_diff
    connect \Y \ns_obs
  end
"""
out = text[:end_at] + chk + text[end_at:]
out = out.replace("1'x", "1'0")
dst.write_text(out, encoding="utf-8", newline="\n")
print("wrote", dst, "inserted at", end_at, "x_to_0", text.count("1'x"))
