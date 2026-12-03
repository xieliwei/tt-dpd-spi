# 4x2 backup sign-off

Backup only. Not the tile that will be ordered. The gain over the 3x2 submission was too small to pay for this die.

## RTL

`src/dpd_s12.v` is the Verilog Yosys read for `option_50mhz_f`. `add12.v`, `gain12.v`, and the wrapper were not edited after that run. A host Yosys `proc` pass reports the same decision-tree fingerprint as that run's synthesis log: 100 full-case rules and 10 empty switches in the process at `dpd_s12.v:495`, 8 full-case rules at line 77, and 5 full-case rules on the rounder.

Placing that RTL again with the same 20 ns constraint (`src/runs/signoff_place20`) reproduced the old slow-corner number exactly: max_ss setup **-5.118361 ns**. A fresh place aimed at 27 ns (`signoff_27ns_b`) did not. The resizer left a high-fanout `sel_r[0]` path on `buf_1` cells, and max_ss setup was **-5.061 ns at 27 ns** (about a 32 ns path). That run is not the sign-off.

## Clock

The layout above was checked again with OpenROAD, same netlist and SPEF, clock period **27 ns**. That is the sign-off. It is not 50 MHz, and it is not the 39.8 MHz zero-slack edge of the old 20 ns run.

| Item | Value |
|---|---|
| Sign-off period | 27 ns |
| Clock | 37.037 MHz (`clock_hz` 37037037) |
| II | 8 |
| Complex rate | 4.630 Msps |
| Placement constraint | 20 ns, so the resizer matches `option_50mhz_f` |

`src/config.json` keeps `CLOCK_PERIOD` 20 so a rebuild hits this layout. `info.yaml` `clock_hz` is the 27 ns sign-off.

### Nine corners at 27 ns

From `results/formal/sta_27ns.txt` (`CORNER_RESULT` lines). Setup must be at least +1.0 ns and hold at least +0.3 ns.

| Corner | Setup (ns) | Hold (ns) |
|---|---:|---:|
| nom_tt_025C_3v30 | +12.965 | +0.817 |
| nom_ss_125C_3v00 | +2.740 | +1.927 |
| nom_ff_n40C_3v60 | +16.423 | +0.349 |
| min_tt_025C_3v30 | +13.239 | +0.816 |
| min_ss_125C_3v00 | +3.432 | +1.924 |
| min_ff_n40C_3v60 | +16.590 | +0.348 |
| max_tt_025C_3v30 | +12.635 | +0.819 |
| max_ss_125C_3v00 | +1.882 | +1.930 |
| max_ff_n40C_3v60 | +16.223 | +0.350 |

Worst setup is max_ss **+1.882 ns**. Worst hold is min_ff **+0.348 ns**.

## Physical checks on `signoff_place20`

Same run as the netlist and SPEF used for the 27 ns STA. `final/metrics.json`:

- `route__drc_errors` 0
- `magic__drc_error__count` 0
- `design__lvs_error__count` 0
- `antenna__violating__nets` 0
- `flow__errors__count` 0

KLayout DRC was skipped. The flow log says `klayout__drc_error__count not reported. KLayout.DRC may have been skipped.`

## Pins

`CLOCK_PORT` is `clk`.

- `ui_in[7:0]` sample byte
- `uo_out[7:0]` result byte
- `uio_oe = 8'b1100_0000`
- `uio_in[5:0] = {mosi, sclk, cs_n, bypass, in_is_q, in_valid}`
- `uio_out[7:6] = {out_is_q/spi_miso, out_valid}`

Reset clears bypass, every coefficient, and the output shift. Coefficients, residual versus standalone, and the shift are SPI registers. No trained coefficient is built into the netlist.

Cocotb (`test/test_dpd.py`, 2/2) checks the integer model in `models/clean50_golden.py`, including `(64, 0)` with `c3 = 64` becoming `(80, 0)`, and `c3 = 0` returning `(64, 0)`. The same tests passed on the post-route netlist with the PDK models compiled `-DFUNCTIONAL` (`GLS_EXIT 0`, `TESTS=2 PASS=2`).

Yosys SAT on the RTL, all `SAT proof finished - no model found: SUCCESS!`:

- bypass (`formal/prove_byp_s12.ys`)
- saturation of `(127, 127)` (`formal/prove_sat_s12.ys`)
- two SPI coefficient sets, 80 then 64 (`formal/prove_two_s12.ys`)

The equivalence run proves 61 of 62 points, including every `uo_out` bit. The remaining point is `u_dpd.rst_ff`, reported as gold `1'x` because that synchronizer flop has no RTL initial. That is not a pass. Gate-level simulation of the same netlist covers reset.
