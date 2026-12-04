# 4x2 sign-off

Backup tile. The submission size is the 3x2. This record is the measured sign-off of the 4x2 build.

## RTL and layout

`src/dpd_s12.v`, `src/add12.v`, `src/gain12.v`, and `src/project.v` are the sources hardened in `src/runs/signoff_place20` (a complete LibreLane flow). The 27 ns sign-off timing is a post-route STA of that layout's netlist (`52-openroad-fillinsertion/tt_um_xieliwei_microdpd.nl.v`) and extracted parasitics (`54-openroad-rcx`), read with `src/timing.sdc` at `CLOCK_PERIOD` 27 (`scripts/sta_27.sh` driving `scripts/sta_one.tcl`, output `results/formal/sta_27ns.txt`).

## Clock

Sign-off clock period is **27.0 ns (37.037 MHz)**; `info.yaml` `clock_hz` is 37037037. At Q-to-Q spacing 8 the complex sample rate is **4.630 Msps**. Worst setup slack is +1.882 ns at `max_ss_125C_3v00`; worst hold slack is +0.348 ns at `min_ff_n40C_3v60`.

## Nine corners (27 ns)

Library `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V family, from `results/formal/sta_27ns.txt` (`CORNER_RESULT` lines). Setup and hold slacks are positive at every corner.

| Corner | Hold (ns) | Setup (ns) |
| --- | ---: | ---: |
| nom_tt_025C_3v30 | 0.817 | 12.965 |
| nom_ss_125C_3v00 | 1.927 | 2.740 |
| nom_ff_n40C_3v60 | 0.349 | 16.423 |
| min_tt_025C_3v30 | 0.816 | 13.239 |
| min_ss_125C_3v00 | 1.924 | 3.432 |
| min_ff_n40C_3v60 | 0.348 | 16.590 |
| max_tt_025C_3v30 | 0.819 | 12.635 |
| max_ss_125C_3v00 | 1.930 | 1.882 |
| max_ff_n40C_3v60 | 0.350 | 16.223 |

## Slew, capacitance, fanout

At `max_ss_125C_3v00` (`55-openroad-stapostpnr/.../checks.rpt`, `final/metrics.json`): 2688 max-transition (slew) violations against the 3.0 ns limit, worst 8.556 ns on `_06275_/B1`, within the ss liberty transition index (top 15.6 ns); 4 max-capacitance violations against the 0.200 pF limit; 61 max-fanout violations against the limit of 10. Max-slew is 0 at the three ff corners.

## Physical

From `src/runs/signoff_place20/final/metrics.json`: routing DRC 0 (`route__drc_errors`), Magic DRC 0 (`magic__drc_error__count`), LVS 0 (`design__lvs_error__count`), antenna 0 violating nets and 0 violating pins. Die area 1440.32 µm × 325.36 µm; 13,062 standard-cell instances. KLayout DRC runs in the shuttle precheck.

## Logic

Cocotb versus `models/clean50_golden.py` (M = 3, order-5 term absent): 2/2 PASS on the RTL (`test/results.xml`) and 2/2 PASS gate-level on the `signoff_place20` netlist with the PDK cell models compiled `-DFUNCTIONAL` (`results/formal/gls_4x2.log`, `GLS_EXIT 0`). The tests are `test_clean50_passthrough_and_c3` and `test_clean50_modes`, including `(64, 0)` with `c3 = 64` mapping to `(80, 0)` and `c3 = 0` returning `(64, 0)`.

Yosys SAT property proofs all report `SAT proof finished - no model found: SUCCESS!`: bypass (`formal/prove_byp_s12.ys`), saturation of `(127, 127)` (`formal/prove_sat_s12.ys`), and two SPI coefficient sets, 80 then 64 (`formal/prove_two_s12.ys`).

Logic equivalence (`scripts/equiv_4x2.ys`, Yosys `equiv_induct` / `equiv_status`, `results/formal/equiv_4x2.log`): 61 of 62 compare points proven, including every `uo_out` bit. The one open point is the reset-synchronizer flop `rst_ff`, reported as gold `1'x` because it has no RTL initial value; the reset sequence is exercised by the gate-level simulation above.

## Host contract

Coefficients, residual versus standalone, and the output shift are SPI registers and reset to 0. Reset clears `dpd_en`, so samples take the latency-matched pass-through path until the host sets `CTRL` bit 0. Residual mode emits the shifted polynomial (`ysat`); standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). The golden agrees with the RTL. Legal Q-to-Q spacing is exactly 8 clocks or 12 or more. The pin contract and register map are in `docs/info.md`; the full datasheet is `docs/datasheet.md`.

Host-measured ACLR improvement of a programmed coefficient set: +4.33 dB at PAC 0x1A with output shift 3, and +4.27 dB at PAC 0x1C with output shift 2.
