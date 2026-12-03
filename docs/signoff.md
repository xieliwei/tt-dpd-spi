# 3x2 sign-off

The Verilog is the source synthesized for `option_6tile_p`, plus one Verilator `DECLFILENAME` waiver comment at the top of each source file. Yosys recorded that source as the combo `always` at line 77, the `gsat` calls at 284–286, the `pack_round` call at 344, the clocked `always` at 400, and `sat8_16(st_p)` at 665. The GDS is a new route of this RTL (`src/runs/signoff_3x2b`). It is not the old 20 ns GDS.

## Clock

Sign-off clock is **30.0 ns** (`src/signoff_30.sdc`, `CLOCK_PERIOD` 30, `info.yaml` `clock_hz` 33333333). The operating clock stays 30 ns / 33333333 Hz. At Q-to-Q spacing 8 the complex sample rate is **4.167 Msps**, above the 4.0 complex Msps radio slot.

Any clock at or below this signed-off clock is legal. Slower clocks keep hold and add setup margin. The post-route STA that produced +2.474 ns setup used `src/signoff_30.sdc`. On the worst setup path at `max_ss_125C_3v00` the capture edge is 30.000 ns and the data required time is 33.063 ns (`55-openroad-stapostpnr/max_ss_125C_3v00/checks.rpt`, slack 2.473932 ns). `clock.rpt` in that corner reports `period_min` 27.53 ns and fmax 36.33 MHz. That fmax is the zero-slack number. Do not tell the host to run at 36.33 MHz. 50 MHz is not claimed. 66 MHz is not a target.

Repair during place-and-route used a tighter 20 ns SDC (`src/pnr_20.sdc`) so the resizer did not drop drive. `src/runs/signoff_3x2b/final/sdc/tt_um_xieliwei_microdpd.sdc` is still that 20 ns constraint (`create_clock` period 20.0000). Do not present that file as the sign-off clock. The nine-corner numbers below are the STA that read `signoff_30.sdc`, not a reading of `final/sdc` and not a 20 ns extrapolation.

Initiation interval is not a register. A complex sample is accepted on the Q strobe. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Spacing 7, 9, 10, and 11 is accepted by the RTL and then the shared issue OR mixes two operands. Spacing of 6 or less in a steady stream drops samples. There is no backpressure flag. Six idle clocks between Q and the next I is spacing 8 and is legal. Seven, eight, or nine idle clocks are spacing 9, 10, 11 and are illegal. Ten or more idle clocks are legal. The host keeps SPI and the sample bus synchronous to `clk`.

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

Worst setup is +2.474 ns at `max_ss_125C_3v00`. Worst hold is +0.410 ns at `min_ff_n40C_3v60`. Setup and hold violation counts are 0 at every corner above. Those checks are clean at the 30 ns sign-off clock.

## Residual timing risk

Max-slew, max-capacitance, and max-fanout are not clean, and no new place-and-route was run to chase them. At `max_ss_125C_3v00`, `checks.rpt` reports 2208 max-slew violations, 57 max-fanout violations, and 3 max-cap violations. The worst data slew is 10.998 ns on `_09995_/D` against the 3 ns limit. That slew is outside the liberty table. Setup and hold are clean at 30 ns. Slew is the remaining hot-corner risk.

## Physical

On `signoff_3x2b`: routing DRC 0 (`route__drc_errors`), Magic DRC 0 (`magic__drc_error__count`), LVS `Circuits match uniquely` and `design__lvs_error__count` 0, antenna violating nets and pins 0. KLayout DRC did not run: `KLAYOUT_DRC_RUNSET` is null and `65-klayout-drc/runtime.txt` is 0.009 s with no DRC report.

## Logic

Cocotb versus `models/mp_dpd_golden.py` (M=3, no fifth-order term, `FRAC_BITS=2`): 4/4 PASS on the RTL and 4/4 PASS gate-level. `make GATES=yes` simulates `test/gate_level_netlist.v`, the same netlist as `src/runs/signoff_3x2b/final/nl/tt_um_xieliwei_microdpd.nl.v`, with the PDK primitives, cell models, and `-DFUNCTIONAL`. The suite keeps the spacing-16 tests and the spacing-8 standalone test. It also checks residual mode at Q-to-Q spacing 8 for output shift 0 and shift 3, bit-exact on both I and Q, on samples other than `(64,0)`. Reset CTRL and the coefficient bytes read 0. With DPD enabled in standalone mode, `c3_i[0]=64` maps (64,0) to (80,0), and `c3_i[0]=0` returns (64,0).

Yosys `sat -prove-asserts` on the committed RTL, all `SUCCESS` (no model found): bypass (`formal/prove_byp_s12.ys`), saturation of (127,127) (`formal/prove_sat_s12.ys`), and two SPI coefficient sets (`formal/prove_two_s12.ys`). The cycle counters reach the asserts, so the proofs are not vacuous.

Equivalence did not pass. `formal/equiv_signoff.ys` models `dffq_1/2/4` with `output reg Q` (`formal/dffq_reg.v`). `equiv_simple` alone, saved in `results/formal/equiv_signoff.log`, reports 2 proved and 51 unproved `$equiv` cells. The unproved gate sides are flop Q pins such as `\_09779_.Q_gate` for `reg_dpd_en`, not `1'x`. One `equiv_induct` (default `-seq 4`) on that same real-Q script proved 15 more of those cells. `equiv_status` in `results/formal/equiv_induct.log` then reports 17 proved and 36 unproved. That run did not close. `results/formal/equiv_rstff.log` is a separate reset-flop experiment and still ends at 38 proved and 15 unproved. Gate-level cocotb on the unmodified netlist is the functional evidence.

## What the host programs

Residual mode emits the shifted polynomial (`ysat`). Standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). The golden agrees with the RTL. Coefficients, residual versus standalone, and the output shift are SPI registers. Reset clears `dpd_en` and leaves standalone mode, so samples take the latency-matched pass-through path until the host sets CTRL bit 0. The bypass pin is held 0 in normal use. The sample contract (Q-to-Q of exactly 8, or 12 or more) is in the clock section and in `docs/info.md`.

Host ACLR of a programmed set, not a constant in the netlist and not the older +8 to +10 dB writeup: about +4.33 dB at PAC 0x1A with shift 3, and about +4.27 dB at PAC 0x1C with shift 2.

Pin contract and the register map are in `docs/info.md`.
