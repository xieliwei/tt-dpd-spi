# 3x2 sign-off

The Verilog is the source synthesized for `option_6tile_p`, plus one Verilator `DECLFILENAME` waiver comment at the top of each source file. Yosys recorded that source as the combo `always` at line 77, the `gsat` calls at 284–286, the `pack_round` call at 344, the clocked `always` at 400, and `sat8_16(st_p)` at 665. The GDS is a new route of this RTL (`src/runs/signoff_3x2b`). It is not the old 20 ns GDS.

## Clock

Sign-off clock is **30.0 ns** (`src/signoff_30.sdc`, `CLOCK_PERIOD` 30, `info.yaml` `clock_hz` 33333333). That is 33.333 MHz. II=8, so the complex sample rate is **4.167 Msps**, above the 4.0 complex Msps radio slot.

Repair during place-and-route used a tighter 20 ns SDC (`src/pnr_20.sdc`) so the resizer did not drop drive. The nine-corner numbers below are the post-route STA that read `signoff_30.sdc`, not a 20 ns extrapolation. 50 MHz does not close on this block and is not claimed. 66 MHz is not a target.

The host must clock `clk` at or below 33.333 MHz and keep SPI and the sample bus synchronous to that clock. A new complex sample may start every 8 clocks.

## Nine corners

Library `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V. Setup and hold worst slack in nanoseconds, from `55-openroad-stapostpnr/summary.rpt`. Every setup slack is above +1.0 ns. Every hold slack is above +0.3 ns. Violation counts are 0.

| Corner | Hold | Setup |
| --- | ---: | ---: |
| nom_tt_025C_3v30 | 0.925 | 15.179 |
| nom_ss_125C_3v00 | 2.130 | 3.719 |
| nom_ff_n40C_3v60 | 0.413 | 18.743 |
| min_tt_025C_3v30 | 0.920 | 15.424 |
| min_ss_125C_3v00 | 2.121 | 4.762 |
| min_ff_n40C_3v60 | 0.410 | 18.890 |
| max_tt_025C_3v30 | 0.930 | 14.889 |
| max_ss_125C_3v00 | 2.141 | 2.474 |
| max_ff_n40C_3v60 | 0.417 | 18.570 |

Worst setup is +2.474 ns at `max_ss_125C_3v00`. Worst hold is +0.410 ns at `min_ff_n40C_3v60`.

Slow-corner max-slew checks still report violations (2208 at `max_ss`). They are not part of this bar.

## Physical

On `signoff_3x2b`: routing DRC 0 (`route__drc_errors`), Magic DRC 0 (`magic__drc_error__count`), LVS `Circuits match uniquely` and `design__lvs_error__count` 0, antenna violating nets and pins 0. KLayout DRC did not run: `KLAYOUT_DRC_RUNSET` is null and `65-klayout-drc/runtime.txt` is 0.009 s with no DRC report.

## Logic

Cocotb versus `models/mp_dpd_golden.py` (M=3, no fifth-order term, `FRAC_BITS=2`): 3/3 on the RTL and 3/3 gate-level on `final/nl/tt_um_xieliwei_microdpd.nl.v` through `make GATES=yes` with the PDK primitives and cell models and `-DFUNCTIONAL`. Reset CTRL and the coefficient bytes read 0. With DPD enabled, `c3_i[0]=64` maps (64,0) to (80,0), and `c3_i[0]=0` returns (64,0).

Yosys `sat -prove-asserts` on the committed RTL, all `SUCCESS` (no model found): bypass (`formal/prove_byp_s12.ys`), saturation of (127,127) (`formal/prove_sat_s12.ys`), and two SPI coefficient sets (`formal/prove_two_s12.ys`). The cycle counters reach the asserts, so the proofs are not vacuous.

Equivalence did not fully close. `formal/equiv_signoff.ys` models `dffq_1/2/4` with `output reg Q` (`formal/dffq_reg.v`). The equiv log has no `1'x` pairing. `equiv_status` reports 31 proven and 22 unproven `$equiv` cells. The unproven gate sides are flop Q pins such as `\_09779_.Q_gate` for `reg_dpd_en`, not `1'x`. The same netlist with the UDP functional flop (Q not a reg) proves 52 and leaves one unproven pair, `u_dpd.rst_ff_gold` against `1'x` (`results/formal/equiv_udp` was not kept; the line is the same failure as the earlier `option_6tile_p` check). Replacing only that flop makes `rst_ff` a real Q and proves it, and then 15 other signals that the UDP run had paired with `1'x` stay unproven (`results/formal/equiv_rstff.log`). Gate-level cocotb on the unmodified netlist is bit-exact, so this is a Yosys equiv gap on the reset-mux versus `$sdff` encoding, not a stimulus mismatch.

## What the host programs

Residual mode is the useful RF mode. Coefficients, residual versus standalone, and the output shift are SPI registers. Reset clears `dpd_en`, so samples take the latency-matched pass-through path until the host sets CTRL bit 0. The bypass pin is held 0 in normal use.

Host ACLR of a programmed set, not a constant in the netlist and not the older +8 to +10 dB writeup: about +4.33 dB at PAC 0x1A with shift 3, and about +4.27 dB at PAC 0x1C with shift 2.

Pin contract and the register map are in `docs/info.md`.
