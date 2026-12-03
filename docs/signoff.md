# 3x2 sign-off

The Verilog is the source synthesized for `option_6tile_p`, plus one Verilator `DECLFILENAME` waiver comment at the top of each source file. The GDS is a new route of this RTL (`src/runs/signoff_3x2d`). It is not the old 20 ns GDS and it is not `signoff_3x2b`.

This route is not sign-off. Max-slew at `max_ss_125C_3v00` is still 146 violations, and every one of those slews is inside the ss liberty index. The full-chip `equiv_status` is still the seq-8 run: 579 proved / 554 unproved. With flops kept and only the chip inputs free, `uo_out` and `uio_out` match at every step through cycle 40 (`results/formal/pin_trace_seq40.log`). The earlier `uio_out[7]` model is not a reachable trace.

## Clock

Sign-off clock is still **30.0 ns** (`src/signoff_30.sdc`, `CLOCK_PERIOD` 30, `info.yaml` `clock_hz` 33333333). At Q-to-Q spacing 8 the complex sample rate is **4.167 Msps**, above the 4.0 complex Msps radio slot. The 30 ns period still has worst setup +2.656 ns and worst hold +0.401 ns, both above the +1.0 ns / +0.3 ns bar. The clock was not slowed. 50 MHz is not claimed. 66 MHz is not a target.

The post-route STA that produced +2.656 ns setup used `src/signoff_30.sdc`. On the worst setup path at `max_ss_125C_3v00` the capture edge is 30.000 ns and the data required time is 33.775 ns (`56-openroad-stapostpnr/max_ss_125C_3v00/checks.rpt`, slack 2.655725 ns, data arrival 31.119 ns). `clock.rpt` in that corner reports `period_min` 27.34 ns and fmax 36.57 MHz. That fmax is the zero-slack number. Do not tell the host to run at 36.57 MHz.

`checks.rpt` for `max_ss_125C_3v00` lists **146** max-slew violations of the 3 ns `set_max_transition` limit. The worst is **6.608873 ns** on `_08746_/A2` (limit 3.000000, slack -3.608873). The smallest of the 146 is 3.008468 ns, on `_08237_/ZN`, `_08239_/A2`, and `_09532_/A1`. Every violated slew parsed from that section is between those two values.

The ss liberty is `gf180mcuD/libs.ref/gf180mcu_fd_sc_mcu7t5v0/lib/gf180mcu_fd_sc_mcu7t5v0__ss_125C_3v00.lib` (`time_unit : 1ns`). `slew_derate_from_library` is 0.5. Rise and fall slew thresholds are 30% and 70%. The four `lu_table_template` headers use a placeholder `index_1` of 1..10. The cell tables override it: 22450 `index_1` lines are exactly `0.02, 0.1275, 0.505, 1.226, 2.349, 3.925, 5.998, 8.61, 11.8, 15.6` nanoseconds on `input_net_transition`. The other 6 `index_1` lines are those template placeholders. 6.608873 ns is below 15.6 ns and below the derated end of that axis, 7.8 ns. All 146 violating slews are inside both bounds. None is past the index. The max_ss setup slack in `ws.max.rpt` is 2.6557246042859717 ns and the max_ff hold slack in `ws.min.rpt` is 0.40144533278325484 ns. Those are in-table lookups. The 146 count is the 3 ns rule, a listed leftover. The table below is what OpenSTA printed.

Repair during place-and-route used a tighter 20 ns SDC (`src/pnr_20.sdc`) so the resizer did not drop drive, then `repair_design` after global route with a 40% slew margin and a 30% capacitance margin. `src/runs/signoff_3x2d/final/sdc/tt_um_xieliwei_microdpd.sdc` is still that 20 ns constraint. Do not present that file as the sign-off clock. The nine-corner numbers below are the STA that read `signoff_30.sdc`.

A 60% post-route slew margin grew the cell area 44.7% and detailed placement failed (`DPL-0036`). A 100 µm max-wire-length repair and a 1.7× max-corner wire capacitance both ran for tens of minutes at one core without producing a new GDS and were stopped. The placed result is the 40% margin route.

Initiation interval is not a register. A complex sample is accepted on the Q strobe. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Spacing 7, 9, 10, and 11 is accepted by the RTL and then the shared issue OR mixes two operands. Spacing of 6 or less in a steady stream drops samples. There is no backpressure flag. Six idle clocks between Q and the next I is spacing 8 and is legal. Seven, eight, or nine idle clocks are spacing 9, 10, 11 and are illegal. Ten or more idle clocks are legal. The host keeps SPI and the sample bus synchronous to `clk`.

## Nine corners

Library `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V. Setup and hold worst slack in nanoseconds, from `src/runs/signoff_3x2d/56-openroad-stapostpnr`. Every setup slack is above +1.0 ns. Every hold slack is above +0.3 ns. Setup and hold violation counts are 0.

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

At `max_ss_125C_3v00`, `checks.rpt` reports **146 max-slew violations**, **0 max-fanout violations**, and **1 max-cap violation**. The worst data slew is 6.608873 ns on `_08746_/A2` against the 3 ns limit. The one capacitance violation is `fanout576/Z` at 0.297 pF against the 0.200 pF limit. It is a signal buffer, not the clock root.

Slew counts at the other corners: nom_tt 2, nom_ss 57, nom_ff 0, min_tt 0, min_ss 25, min_ff 0, max_tt 4, max_ff 0. Fanout is 0 at `max_ss`. Capacitance is 1 at every corner in that report.

`signoff_3x2b` had 2208 max-slew, 57 max-fanout, and 3 max-cap at this corner. This route cleared fanout (CTS sink clusters of 10) and cut the slew count. It did not reach 0.

## Driver upsize (`signoff_3x2e`)

The 146 max_ss violators are 50 driver instances. 38 had a larger master and were replaced one drive step up (`oai21_2` to `oai21_4`, `dffq_1` to `dffq_2`, `buf_4` to `buf_8` on `fanout576`, and the same kind of step on the rest). The 12 already at the largest master (`nor4_4`, `aoi221_4`, `aoi21_4`, `nor3_4`, `oai31_4`) each got one `buf_4` named `slewfix*`. The edit started from the pre-fill routed database of `signoff_3x2d`. Detailed placement displacement was 2809.5 µm, check_placement returned 0, and the wires were ripped and routed again with 4 threads. The detail router finished at 0 violations. Antenna repair inserted 13 diodes, the second detail route finished at 0 violations, and `check_antennas` reported 0 net violations and 0 pin violations. Magic DRC and LVS were not run on this route.

Post-route STA used the Verilog netlist plus the extracted SPEF and `src/signoff_30.sdc`. At `max_ss_125C_3v00` the worst setup is +2.155 ns and the worst hold is +1.574 ns. Max-slew violations are **196**, worst 6.64 ns on `_08777_/A2`. Max-cap violations are 7. Max-fanout violations are 0. 196 is more than the 146 on `signoff_3x2d`, so this route is not the one kept. The nine corners of this attempt:

| Corner | Hold | Setup | Slew | Cap |
| --- | ---: | ---: | ---: | ---: |
| nom_tt_025C_3v30 | 0.808 | 15.566 | 2 | 5 |
| nom_ss_125C_3v00 | 1.752 | 3.320 | 117 | 5 |
| nom_ff_n40C_3v60 | 0.336 | 18.977 | 0 | 5 |
| min_tt_025C_3v30 | 0.823 | 15.795 | 0 | 3 |
| min_ss_125C_3v00 | 1.900 | 4.262 | 75 | 3 |
| min_ff_n40C_3v60 | 0.345 | 19.114 | 0 | 3 |
| max_tt_025C_3v30 | 0.790 | 15.287 | 2 | 6 |
| max_ss_125C_3v00 | 1.574 | 2.155 | 196 | 7 |
| max_ff_n40C_3v60 | 0.325 | 18.811 | 0 | 6 |

Every setup slack is above +1.0 ns and every hold slack is above +0.3 ns. The slew count is not 0, and 196 pins is not a short leftover list. The clock stays 30 ns.

## Physical

On `signoff_3x2d`: routing DRC 0 (`route__drc_errors`), Magic DRC 0 (`magic__drc_error__count`), LVS `design__lvs_error__count` 0, antenna violating nets and pins 0. KLayout DRC did not run: the same null runset as `signoff_3x2b`.

## Logic

Cocotb versus `models/mp_dpd_golden.py` (M=3, no fifth-order term, `FRAC_BITS=2`): 4/4 PASS on the RTL and 4/4 PASS gate-level on this netlist. `make GATES=yes` simulates `test/gate_level_netlist.v`, copied from `src/runs/signoff_3x2d/final/nl/tt_um_xieliwei_microdpd.nl.v`, with the PDK primitives, cell models, and `-DFUNCTIONAL`. The suite keeps the spacing-16 tests and the spacing-8 standalone test. It also checks residual mode at Q-to-Q spacing 8 for output shift 0 and shift 3, bit-exact on both I and Q, on samples other than `(64,0)`. Reset CTRL and the coefficient bytes read 0. With DPD enabled in standalone mode, `c3_i[0]=64` maps (64,0) to (80,0), and `c3_i[0]=0` returns (64,0).

Yosys `sat -prove-asserts` on the committed RTL was not re-run. The RTL schedule was not edited.

Equivalence did not pass. `formal/equiv_signoff.ys` models `dffq_1/2/4` with `output reg Q` and `initial Q = 0` (`formal/dffq_reg.v`). `rst_ff` is that same cell: while `rst_n` is low its D is `rst_slow` (`rst_n` through six inversions), so the reset value is 0. Escaped gate bits are rewritten to vectors by `formal/split_nl_bits.py` before the compare. The seq-8 run on `signoff_3x2d`, still in commit `ab7b5ca`, reported **579 proved and 554 unproved** `$equiv` cells, with no gate side equal to `1'x`.

A full register write is 16 counted SCLK rises. With `rst_ff`/`rst_s` and the two-flop CS synchronizer, the 16th rise is cycle 32 when SCLK toggles every cycle. `equiv_induct -seq 36` was run on the same `signoff_3x2d` netlist with a 30 minute bound (`results/formal/equiv_signoff.log`, exit 124). The base case from the zero initial state existed through step 19. The induction step failed at every completed depth through step 18. The process was killed while proving induction step 19, before `equiv_status`. There is no new proved/unproved count.

An output-port proof, not a full-state proof, is `formal/equiv_outputs.ys`. It builds a miter whose `trigger` is 1 when `uo_out`, `uio_out`, or `uio_oe` differ, and runs `sat -tempinduct-baseonly -maxsteps 96 -set-init-zero -prove trigger 0`. `results/formal/equiv_outputs.log` proves the base case through length 42 and was killed by a 25 minute bound while solving length 43 (exit 124). Length 42 covers one 16-bit SPI write. It does not cover a second write. No `$equiv` status was produced, and this is not a claim that equivalence passed.

The combinational clouds were checked by `equiv_simple` with a 20 minute bound (`scripts/run_equiv_clouds.sh`). `dffq_reg.v` is a real reg with power-on 0, and `setundef -zero -undriven -init` runs before the cut, so the nets are not `1'x`. `dffunmap` folds enable and reset into the flop D. Equal-width Q wires become tied free inputs (`formal/cut_expose.ys`). The six shorter gate vectors are tied only on the overlap (`formal/cut_overlap.ys`): `opb_i` and `opb_q` bits `[19:0]` (gold is 24), `spi_shift_in` `[6:0]` (gold is 8), and `t01`, `t11`, `t21` `[10:0]` (gold is 12). The extra RTL-only bits are not ports. `mosi_sync` stays internal. Each run finished in about a minute. A cloud passes only when its unproved count is 0. None do.

Adder low halves (`results/formal/equiv_addlo.log`): **0 proved, 39 unproved**. Every cell is a counterexample at sequence length 0. The signals are `\u_dpd.lo0 [0]` through `[12]`, and the same for `lo1` and `lo2`. The gate side of each bit is the `and2` `A2` pin tied to that `lo*` bit (`_07976_` through `_08014_`). The pair is the `lo*` net. Bit 0 of `lo2` is 2 gold cells against 7 gate cells, 0 shared. The overlap tie did not remove the counterexample.

`y_rnd` (`results/formal/equiv_yrnd.log`): **0 proved, 19 unproved**. Bits 0 through 4 have no gate flop and are not cells. The cells are `\ns_y5` through `\ns_y23`. Gold is `$auto$rtlil.cc:2914:Mux$4417`, the reset mux around the enable mux: `rst_s ? (en ? D : Q) : 0`, with D = `{pack_round[23:4], acc_p[3:0]}`. Gate is the D pin of `dffq` `_10743_` through `_10761_`. Current Q bits 5 through 23 are the tied inputs `ov_yrnd5` through `ov_yrnd23`. `\ns_y5` failed at sequence length 0 (2058 literals) and again at length 1 (9713 literals, sequence limit). The pair is the full next-state against the gate D, and it still differs.

Product wires exist on the gate, narrower than the RTL (`formal/nl_bits.v`): `p0a_w`, `p1a_w`, `p2a_w`, `p0b_w`, `p1b_w`, `p2b_w`, `pr0_w`, `pr1_w`, and `pr2_w` are all `wire [11:0]`. Gold `p*a_w` is 14 bits and gold `p*b_w` / `pr*_w` are 20 bits. The miter compares `[11:0]` as `ov_*` ports. Bits above `[11]` are not ports. `t02`, `t03`, `t12`, `t13`, `t22`, and `t23` have no gate wire of that name.

Polynomial cloud (`results/formal/equiv_poly.log`): **18 proved, 144 unproved**, 162 cells in 15 groups. The 18 proved cells are `\ov_p0b_w [0]` through `[5]`, and the same six bits of `ov_p1b_w` and `ov_p2b_w`. Each proved cell is `A = 1'0, B = 1'0`. The other product bits are counterexamples, and several are still an untied flop rather than the sum. `\ov_p0a_w [0]` is gold `\u_dpd.t00 [0]` against gate `\_10046_.Q`. `\ov_p0a_w [3]` is the `p0a_w` net against `and2` `A2` of `_07499_`. `\ov_p0b_w [6]` is gold `\u_dpd.t02 [0]` against gate `\_10069_.Q`. `\ov_pr0_w [0]` is gold `\u_dpd.p0a [0]` against `\_10184_.Q`, and `\ov_pr0_w [6]` is `\u_dpd.u_pr0.lo [6]`. The high slices are **0 proved, 54 unproved**: `u_p0b`, `u_p1b`, and `u_p2b`, each `hi0 [0]` through `[8]` and `hi1 [0]` through `[8]`. `\u_dpd.u_p0b.hi1 [0]` failed at sequence length 0 and at length 1 (sequence limit); the gate name in the miter is the `oai21` pin of `_07565_`. The full-chip miter is still 579 proved and 554 unproved. The chip is not a sign-off.

Length-0 SAT on the cut miter (`results/formal/pin_obs_sat.log`) can make `\u_dpd.lo2 [0]` or `\ns_y5` differ and put gold `uio_out[7]` at 1 while the gate bit is 0. Those models assign internal cut ports after the flops were deleted, so they are not chip traces. The reachable check keeps the flops (`formal/pin_trace.ys`, `clk2fflogic`, power-on 0, real `dff` Q, no `1'x`). The only free inputs are `clk`, `rst_n`, `ena`, `ui_in`, and `uio_in`. `uio_oe` is not in the miter. Proving `trigger = 0` succeeded at SAT step 1 and step 2 (`results/formal/pin_trace.log`). The same miter then proved every step through step 8 (8 proof constraints) and every step through step 20 (20 proof constraints) in `results/formal/pin_trace_seq.log`. Seq 40, one process, proved every step through step 40 (40 proof constraints) in `results/formal/pin_trace_seq40.log`: `SAT proof finished - no model found: SUCCESS!`. That depth covers one 16-bit SPI write, which completes at cycle 32. The earlier `uio_out[7]` model is not a reachable trace. The full-chip miter is still 579 proved and 554 unproved. The chip is not a sign-off.

## What the host programs

Residual mode emits the shifted polynomial (`ysat`). Standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). The golden agrees with the RTL. Coefficients, residual versus standalone, and the output shift are SPI registers. Reset clears `dpd_en` and leaves standalone mode, so samples take the latency-matched pass-through path until the host sets CTRL bit 0. The bypass pin is held 0 in normal use. The sample contract (Q-to-Q of exactly 8, or 12 or more) is in the clock section and in `docs/info.md`.

Host ACLR of a programmed set, not a constant in the netlist and not the older +8 to +10 dB writeup: about +4.33 dB at PAC 0x1A with shift 3, and about +4.27 dB at PAC 0x1C with shift 2.

Pin contract and the register map are in `docs/info.md`.
