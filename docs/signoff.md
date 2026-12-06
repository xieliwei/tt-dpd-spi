# 3x2 sign-off

Sign-off of `tt_um_xieliwei_microdpd` on the Tiny Tapeout `gf180mcuD` 3x2 tile (1075.76 µm × 325.36 µm), standard cells `gf180mcu_fd_sc_mcu7t5v0` (7-track), 3.3 V. The hardened run is `src/runs/signoff_3x2d` (LibreLane 3.0.14) built from the committed RTL (`src/project.v`, `src/dpd_s12.v`, `src/add12.v`, `src/gain12.v`).

## Clock

The sign-off clock is **30.0 ns** (`src/signoff_30.sdc`, `CLOCK_PERIOD` 30, `info.yaml` `clock_hz` 33333333). At Q-to-Q spacing 8 the complex sample rate is 4.167 Msps; a host clocking at 32.000 MHz gives exactly 4.0 complex Msps at spacing 8. Any clock at or below the rated 33.333 MHz is legal.

Placement and routing used the tighter 20 ns `src/pnr_20.sdc` so the resizer kept drive strength, with `repair_design` after global route at a 40 % slew margin and a 30 % capacitance margin. Post-route sign-off STA read the rated 30 ns `src/signoff_30.sdc`; the nine-corner numbers below are from that STA. The constraint saved inside the run at `final/sdc` is the 20 ns PnR SDC and is not the sign-off clock; `src/signoff_30.sdc` is the canonical sign-off constraint.

On the worst setup path at `max_ss_125C_3v00` the capture edge is 30.000 ns and the data-required time is 33.775 ns (slack +2.656 ns). `clock.rpt` at that corner reports `period_min` 27.34 ns (fmax 36.57 MHz).

## Nine corners

Library `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V. Worst setup and hold slack in nanoseconds, from `src/runs/signoff_3x2d/56-openroad-stapostpnr`. Setup and hold violation counts are 0 at every corner.

| Corner | Hold | Setup |
| --- | ---: | ---: |
| nom_tt_025C_3v30 | 0.916 | 15.248 |
| nom_ss_125C_3v00 | 2.128 | 3.751 |
| nom_ff_n40C_3v60 | 0.403 | 18.784 |
| min_tt_025C_3v30 | 0.919 | 15.519 |
| min_ss_125C_3v00 | 2.132 | 4.671 |
| min_ff_n40C_3v60 | 0.404 | 18.946 |
| max_tt_025C_3v30 | 0.914 | 14.924 |
| max_ss_125C_3v00 | 2.027 | 2.656 |
| max_ff_n40C_3v60 | 0.401 | 18.590 |

Worst setup is +2.656 ns at `max_ss_125C_3v00`. Worst hold is +0.401 ns at `max_ff_n40C_3v60`.

## Slew, capacitance, fanout

At `max_ss_125C_3v00`, `checks.rpt` reports **146 max-slew violations**, **1 max-capacitance violation**, and **0 max-fanout violations** against the design-rule limits (3.0 ns transition, 0.200 pF, fanout 10). The worst data slew is 6.609 ns on `_08746_/A2`; all 146 violating slews (3.008–6.609 ns) are inside the ss-corner `input_net_transition` index, whose top entry is 15.6 ns. The one capacitance violation is the signal buffer `fanout576/Z` at 0.297 pF.

Max-slew counts at the other corners: nom_tt 2, nom_ss 57, nom_ff 0, min_tt 0, min_ss 25, min_ff 0, max_tt 4, max_ff 0. Max-fanout is 0 at every corner; max-capacitance is 1 at every corner.

## Physical

On `src/runs/signoff_3x2d`: 12,169 standard-cell instances, routing DRC 0 (`route__drc_errors`), Magic DRC 0 (`magic__drc_error__count`), LVS 0 (`design__lvs_error__count`), antenna 0 violating nets and 0 violating pins. Routing is Metal1–Metal4.

## Verification

- **cocotb, RTL:** 4/4 PASS (`test/test_mp.py` vs `models/mp_dpd_golden.py`).
- **cocotb, gate-level (GLS):** 4/4 PASS on `test/gate_level_netlist.v`, which is SHA-256-identical to `src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v`, so the gate run is the signed-off netlist. The suite covers back-to-back SPI register writes and a long randomized sample stream.
- **Formal pin-observable equivalence:** `formal/pin_oe_build.ys` + `formal/pin_oe_sat40.ys` prove `uo_out`, `uio_out`, **and** `uio_oe` equal between the RTL and the post-route netlist for every length-40 input sequence from the reset (power-on 0) state, with flops kept (`clk2fflogic`) and no `1'x` nodes. Cycle 40 covers reset plus one full 16-bit SPI write (16th counted SCLK rise at cycle 32).
- **RTL assertion proofs:** `formal/prove_byp_s12.ys`, `prove_sat_s12.ys`, and `prove_two_s12.ys` (`sat -prove-asserts`) pass for the bypass, saturation, and two-sample properties.

Verification is by simulation (cocotb on RTL and the signed-off netlist) plus bounded formal pin-observable equivalence and RTL assertion proofs. Exhaustive bit-level netlist equivalence is outside this scope.

## Sample bus

A complex sample is accepted on the Q strobe. Legal Q-to-Q spacing is exactly 8 clocks, or 12 or more; spacing 7, 9, 10, 11 is accepted and then the shared issue path mixes two operands, and spacing of 6 or fewer in a steady stream drops samples. There is no backpressure flag. The host keeps SPI and the sample bus synchronous to `clk`.
