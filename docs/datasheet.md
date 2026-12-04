# MicroDPD 3x2 — Digital Predistortion Coprocessor

**Part / project:** `tt_um_xieliwei_microdpd`  ·  **Silicon ID:** architecture 2, version 1 (`STATUS = 0x21`)
**Target:** Tiny Tapeout GF180MCU shuttle  ·  **Process:** GlobalFoundries 180 nm MCU (`gf180mcuD`)  ·  **Std cells:** `gf180mcu_fd_sc_mcu7t5v0`  ·  **Supply:** 3.3 V  ·  **Tile:** 3x2 (1075.76 µm × 325.36 µm)
**Document revision:** A — 2026-12-04  ·  **Submission branch:** `tt-submit-3x2`

MicroDPD is a runtime-programmable 3-tap memory-polynomial digital predistortion (DPD) coprocessor for a transmit signal chain. It applies odd-order (1st and 3rd) predistortion to an already-pulse-shaped complex sample stream and returns the predistorted stream, all inside one Tiny Tapeout 3x2 tile. Every coefficient, the operating mode, and the output shift are SPI registers; nothing is hard-wired from a power-amplifier training run.

---

## 1. Features

- **3-tap memory polynomial**, odd orders 1 and 3. The 5th-order path exists in the register map but is **disabled in hardware** (`USE_K5 = 0`): the `c5` registers store and read back but do not enter the datapath.
- **Fully runtime-programmable over SPI** — all coefficients, mode select, and output shift. No PA-training constants in the netlist.
- **Three operating modes:** *bypass* (latency-matched pass-through), *residual* (shifted polynomial), *standalone* (sample + truncated polynomial).
- **8-bit signed sample in / 8-bit signed sample out**, interleaved I then Q on a shared bus with valid / lane-select strobes.
- **SPI slave**, mode 0, 16-bit frames `{rw, addr[6:0], data[7:0]}`, MSB first; read-back on a shared MISO pin.
- **Transparent at reset** — DPD disabled, coefficients 0, shift 0, so the block passes samples through (latency-matched) until the host enables it. Safe to place in a live path before it is trained.
- **Signed-off operating clock 33.333 MHz (30 ns)** → **4.167 complex Msps** at Q-to-Q spacing 8; covers a 4.0 Msps radio slot (clean match at 32 MHz / spacing 8).
- **Single clock domain**, no on-chip analog; the host owns `clk`, the sample bus, and SPI.
- **Verification:** cocotb 4/4 on RTL and 4/4 on the signed-off gate-level netlist (SHA-256-identical), plus bounded pin-observable formal equivalence (including `uio_oe`) through cycle 40.

---

## 2. Description — what you get

MicroDPD is a **post-RRC coprocessor**. In a typical transmitter the host FPGA or MCU keeps the baseband FIFO, the RRC pulse-shaping filter, the framing/packer, and the LVDS / DAC interface. MicroDPD sits in the stream *after* pulse shaping and *before* the DAC: it reads the shaped complex samples, applies the memory-polynomial predistortion, and hands the predistorted complex samples straight back to the host logic.

You get:

- A hardened 3x2 GF180MCU macro (`tt_um_xieliwei_microdpd`) with a documented pin contract and SPI register map.
- A programmable odd-order memory-polynomial engine (orders 1 & 3, 3 memory taps) whose coefficients you load at runtime.
- A deterministic, single-clock-domain datapath with a fixed sample-issue schedule (no backpressure handshake — the host meets the spacing contract).
- Latency-matched bypass so the block is transparent when disabled.
- A golden Python reference model (`models/mp_dpd_golden.py`) and a cocotb test suite that passes on both RTL and the signed-off netlist.

What you do **not** get on-chip: pulse shaping, FIFO/rate buffering, framing, DAC, or any analog. Those stay in the host.

---

## 3. Operating conditions

The recommended window is the set of STA sign-off corners (`config.json` → `STA_CORNERS`, `gf180mcu_fd_sc_mcu7t5v0` libraries). Absolute-maximum electrical ratings are set by the Tiny Tapeout GF180MCU platform and pad frame and are not separately characterized in this IP's sign-off.

| Parameter | Min | Typ | Max | Unit | Source |
| --- | ---: | ---: | ---: | --- | --- |
| Core / IO supply `VDD` | 3.0 | 3.3 | 3.6 | V | STA corners (ss / tt / ff), `VDD_PIN_VOLTAGE` |
| Junction temperature `Tj` | −40 | 25 | 125 | °C | STA corners (ff / tt / ss) |
| Clock frequency `clk` | 0 | — | 33.333 | MHz | `signoff_30.sdc`, `info.yaml` `clock_hz` |
| Clock period | 30 | — | — | ns | `CLOCK_PERIOD = 30` |

Notes

- Any clock **at or below 33.333 MHz is legal**. Slower clocks add setup margin and keep hold.
- The zero-slack post-route `fmax` at `max_ss` is 36.57 MHz (`period_min` 27.34 ns). **That is a characterization number, not an operating rating — do not clock the block at 36.57 MHz.** 50 MHz is not claimed; 66 MHz is not a target.
- **Absolute-maximum ratings** (supply/pin overvoltage, ESD, latch-up) follow the GF180MCU PDK and the Tiny Tapeout harness; they are outside this IP's STA/physical sign-off.

---

## 4. AC timing

### 4.1 Clock and nine-corner margins

Sign-off clock is **30.0 ns (33.333 MHz)**, constrained by `src/signoff_30.sdc`. Worst-slack numbers are post-route STA on `src/runs/signoff_3x2d` (`56-openroad-stapostpnr`), nine corners, `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V family. Setup and hold violation counts are 0 at every corner.

| Corner | Hold slack (ns) | Setup slack (ns) |
| --- | ---: | ---: |
| nom_tt_025C_3v30 | 0.916 | 15.248 |
| nom_ss_125C_3v00 | 2.128 | 3.751 |
| nom_ff_n40C_3v60 | 0.403 | 18.784 |
| min_tt_025C_3v30 | 0.919 | 15.519 |
| min_ss_125C_3v00 | 2.132 | 4.671 |
| min_ff_n40C_3v60 | 0.404 | 18.946 |
| max_tt_025C_3v30 | 0.914 | 14.924 |
| max_ss_125C_3v00 | 2.027 | **2.656** |
| max_ff_n40C_3v60 | **0.401** | 18.590 |

- **Worst setup +2.656 ns** at `max_ss_125C_3v00` (capture edge 30.000 ns, data required 33.775 ns). **Worst hold +0.401 ns** at `max_ff_n40C_3v60`. Both clear the +1.0 ns / +0.3 ns bar.
- The place-and-route database used a tighter 20 ns SDC (`pnr_20.sdc`) for repair only; the final `…/final/sdc` file still holds that 20 ns constraint and is **not** the sign-off clock. The nine-corner numbers above are from the run that read `signoff_30.sdc`.

### 4.2 Sample-bus spacing rules

The initiation interval is **not** a register. A complex sample is accepted on the **Q strobe** (`in_valid` high, `in_is_q` high) when a compute slot is free.

| Q-to-Q spacing (clocks) | Equivalent idle clocks between Q and next I | Legal? |
| --- | --- | --- |
| exactly 8 | 6 | Yes |
| 7 | 5 | No — issue OR mixes operands |
| 9, 10, 11 | 7, 8, 9 | No — issue OR mixes operands |
| 12 or more | 10 or more | Yes |
| 6 or less (steady stream) | — | Drops samples |

There is **no backpressure flag**. The host must hold spacing of exactly 8, or 12 or more, and keep the SPI and sample pins synchronous to `clk`.

### 4.3 SPI timing

- SPI **mode 0**: MOSI sampled on the SCLK **rising** edge; one 16-bit frame per chip-select-low burst, MSB first.
- Inputs are resynchronized to `clk`: 2-flop chip-select synchronizer, 3-flop SCLK synchronizer, 2-flop MOSI. A write **commits on the 16th counted SCLK rise**.
- On a read (`rw = 0`), the addressed register byte is shifted out on `uio[7]` (MISO) while `spi_cs_n` is low, MSB first.

---

## 5. Pinout / Tiny Tapeout mux mapping

The block uses the standard Tiny Tapeout user interface. `uio_oe = 8'b1100_0000`, so `uio[7:6]` are chip outputs and `uio[5:0]` are chip inputs.

| TT signal | Dir | MicroDPD function |
| --- | --- | --- |
| `ui_in[7:0]` | in | Signed sample in (`ui_in[7]` = sign); I or Q per `in_is_q` |
| `uo_out[7:0]` | out | Signed sample out (`uo_out[7]` = sign) |
| `uio_in[0]` | in | `in_valid` |
| `uio_in[1]` | in | `in_is_q` (0 = I, 1 = Q) |
| `uio_in[2]` | in | `bypass` (1 = force latency-matched pass-through) |
| `uio_in[3]` | in | `spi_cs_n` (active low) |
| `uio_in[4]` | in | `spi_sclk` (mode 0) |
| `uio_in[5]` | in | `spi_mosi` |
| `uio_out[6]` | out | `out_valid` |
| `uio_out[7]` | out | `out_is_q`, **or** `spi_miso` while `spi_cs_n` is low |
| `clk` | in | Operating clock, 30 ns / 33.333 MHz (slower is legal) |
| `rst_n` | in | Active-low reset (internally de-glitched to a 6-inversion delayed release) |
| `ena` | in | Tile enable (driven by the TT harness) |

---

## 6. Functional block overview

MicroDPD is the shaded block below. The host keeps everything else.

```
  Host FPGA / MCU                                   MicroDPD (ASIC, 3x2 tile)
  ---------------------------------------------     ---------------------------
  baseband -> FIFO -> RRC pulse shaper -----(I/Q)-->  3-tap memory polynomial
                                                      (orders 1 & 3, II-scheduled)
                                                             |
       LVDS / DAC <- packer <-----------------(I/Q)----------+
                       |                                 SPI <- control / coeffs / shift
                       v
                    PA / RF
```

- **On-chip:** the post-RRC predistortion engine, the SPI register file, the sample-issue scheduler, saturation/rounding, and the output shift.
- **In the host:** FIFO/rate buffering, the RRC filter, framing/packer, LVDS/DAC, and the SPI master.
- The engine issues work on a fixed internal schedule; the complex sample is accepted on the Q strobe. Results return as I then Q on `uo_out` with `out_valid` / `out_is_q`.

---

## 7. Operating modes

Mode is selected by the `CTRL` register (`0x00`) and the `bypass` pin. The polynomial runs only when `dpd_en` is set and `bypass` is low.

| Mode | Condition | Output | Notes |
| --- | --- | --- | --- |
| Bypass | `bypass` pin = 1, **or** `dpd_en` = 0 | Sample, latency-matched | Transparent pass-through; the datapath delay is matched so timing is unchanged |
| Standalone | `dpd_en` = 1, `residual_mode` = 0 | `sample + truncated polynomial` (`sat8_16(st)`) | Emits the predistorted sample directly |
| Residual | `dpd_en` = 1, `residual_mode` = 1 | Shifted saturated polynomial (`ysat`) | Emits only the correction term, scaled by `out_shift` |

**Reset defaults:** `dpd_en = 0`, `residual_mode = 0`, `out_shift = 0`, all coefficients 0. The block therefore powers up in standalone mode on the latency-matched pass-through path (transparent) until the host writes `CTRL`.

---

## 8. SPI register map

Frame: `{rw, addr[6:0], data[7:0]}`, 16 bits, MSB first. `rw = 1` writes; `rw = 0` reads (data shifted out on `uio[7]` / MISO).

| Addr | Name | Reset | Access | Contents |
| --- | --- | --- | --- | --- |
| `0x00` | `CTRL` | `0x00` | R/W | `[0]` `dpd_en`, `[1]` `residual_mode`, `[2]` `flush` (write 1 to pulse; reads 0), `[5:4]` `out_shift` |
| `0x01` | `STATUS` | `0x21` | R | `[7:4]` architecture = 2, `[3:0]` version = 1 |
| `0x08`–`0x0D` | `c1[0..2]` | `0x00` | R/W | Order-1 taps. Real (I) at even addr, imag (Q) at odd addr; tap index = (addr−0x08)/2 |
| `0x10`–`0x15` | `c3[0..2]` | `0x00` | R/W | Order-3 taps. Real (I) at even addr, imag (Q) at odd addr; tap index = (addr−0x10)/2 |
| `0x18`–`0x1D` | `c5[0..2]` | `0x00` | R/W | Order-5 taps. **Stored and read back only — not used by the datapath** (`USE_K5 = 0`) |

- **Coefficient format:** signed 8-bit **Q2.6** (value = raw / 64; range −2.0 … +1.984375, step 2⁻⁶).
- **Address layout within a coefficient block:** `addr[0]` selects imag (1) vs real (0); `addr[2:1]` selects the memory tap 0/1/2. Example: `0x10` = `c3_i[0]`, `0x11` = `c3_q[0]`, `0x12` = `c3_i[1]`.
- `flush` (`CTRL[2]`) clears the delay-line / tap memory for one cycle; it always reads back as 0.

---

## 9. Host programming sequence

1. **Reset.** Hold `rst_n` low ≥ 5 clocks, release. `CTRL` and all coefficient bytes read back 0; the block is transparent (standalone, DPD off).
2. **Load coefficients** over SPI (`rw = 1`). Write order-1 taps at `0x08`–`0x0D` and order-3 taps at `0x10`–`0x15` — real at even addresses, imag at odd, Q2.6 format. (`c5` at `0x18`–`0x1D` may be written but has no datapath effect.)
3. **Select mode and shift.** Write `CTRL` with `dpd_en = 1`, `residual_mode` as desired, and `out_shift` in `[5:4]`.
4. **Stream samples.** Drive `ui_in` with the signed sample, assert `in_valid`, present **I first** (`in_is_q = 0`) then **Q** (`in_is_q = 1`), holding Q-to-Q spacing of exactly 8 or ≥ 12 clocks. Results return as I then Q on `uo_out` with `out_valid` / `out_is_q`.
5. **Read back (optional).** Issue a read frame (`rw = 0`) and sample `uio[7]` (MISO) while `spi_cs_n` is low.

**Worked example (also a regression test).** After reset, write `c3_i[0]` (`0x10`) = `64`, write `CTRL` = `0x01` (standalone, DPD on, shift 0), then stream `(I, Q) = (64, 0)` at legal spacing. The output is `(80, 0)`. Write `c3_i[0]` back to `0` and the same input returns `(64, 0)`.

---

## 10. Verification and quality status

| Check | Result | Evidence |
| --- | --- | --- |
| cocotb functional, RTL | **4 / 4 PASS** | `test/test_mp.py` vs `models/mp_dpd_golden.py` |
| cocotb functional, gate-level (GLS) | **4 / 4 PASS** | Re-run 2026-12-04, icarus; netlist SHA-256-identical to the signed-off `…/final/nl` |
| Pin-observable formal equivalence incl. `uio_oe` | **PASS through cycle 40** | `pin_oe_sat40.log` — `uo_out`, `uio_out`, `uio_oe` equal for every length-40 input sequence from reset |
| Routing DRC | 0 errors | `signoff_3x2d` `route__drc_errors` |
| Magic DRC | 0 errors | `signoff_3x2d` `magic__drc_error__count` |
| LVS | 0 errors | `signoff_3x2d` `design__lvs_error__count` |
| Antenna | 0 violating nets / pins | `signoff_3x2d` |
| Setup / hold (9 corners) | 0 / 0 violations | `56-openroad-stapostpnr` |

- The four cocotb tests are `test_mp_core_full`, `test_mp_back_to_back_ii8`, `test_reset_defaults_and_c3_64`, and `test_mp_residual_ii8_shift0_and_shift3` (residual mode checked bit-exact at spacing 8 for output shift 0 and 3). The golden reference is configured M = 3, `USE_K5 = 0`, `FRAC_BITS = 2`.
- The GLS netlist simulated is byte-for-byte the signed-off netlist, so the gate run exercises the hardened design.
- The pin-observable proof covers reset plus one full 16-bit SPI write (16th SCLK rise at cycle 32), with real flop power-on 0 and no `1'x` nodes.

> **This IP is not claimed to be a formally proven bit-exact netlist.** See §11.

---

## 11. Limitations and application notes

- **Full bit-level netlist equivalence is open.** The combinational `$equiv` run does not close: 579 proved / 554 unproved at seq-8, and 1131 unproved after `equiv_simple` with induction non-convergent in the current seq-36 run. The unproved cells are synthesis-restructured internal arithmetic (product wires `p*a_w`/`p*b_w`/`pr*_w` are 12 bits on the gate where the RTL is 14/20; the adder low-halves and the `y_rnd` next state are re-optimized). These nets are **observably (pin) equal but not bit-identical** to the RTL. The guarantee this route meets is **pin-observable equivalence through cycle 40 (with `uio_oe`)** plus GLS 4/4 — not bit-level netlist equivalence.
- **Max-slew is not clean.** At `max_ss_125C_3v00` there are **146 violations** of the 3 ns transition rule (worst 6.609 ns on `_08746_/A2`), **0 max-fanout**, and **1 max-cap** (0.297 pF on a signal buffer `fanout576/Z`, not the clock root). Every violating slew sits inside the ss-liberty transition index (0.02 … 15.6 ns), so it is a listed rule leftover, not an out-of-table extrapolation. A one-step driver-upsize experiment (`signoff_3x2e`) made slew worse (196 violations) and was **not** kept.
- **KLayout DRC was skipped locally** (null runset); the shuttle precheck runs it in CI. Routing/Magic DRC and LVS are clean.
- **Operating-clock ceiling is 33.333 MHz.** Do not treat the 36.57 MHz zero-slack `fmax` as a usable rating.
- **No backpressure.** Illegal Q-to-Q spacing (7, 9, 10, 11) corrupts the result via the shared issue OR; spacing ≤ 6 drops samples. The host must obey §4.2.
- **Fifth-order disabled.** `USE_K5 = 0`; the `c5` registers are read-back-only placeholders.
- **Production-FPGA carrier not fully wired.** As pinned today the design is validated against the Tiny Tapeout harness / lab host; the production FPGA (QN48) carrier wiring is **not** complete. Resolve the QN48 pin mapping before a production FPGA build.
- **Measured ACLR is host- and setting-specific.** For one programmed coefficient set the host measured about **+4.33 dB ACLR improvement at PAC 0x1A with output shift 3**, and about **+4.27 dB at PAC 0x1C with shift 2**. These are host measurements of a specific program on a specific PA drive, not a guaranteed netlist specification. Earlier "+8 to +10 dB" figures are superseded and should not be quoted.

---

## 12. Ordering / submission

| Item | Value |
| --- | --- |
| Project / top module | `tt_um_xieliwei_microdpd` |
| Tile | 3x2 (1075.76 µm × 325.36 µm) |
| Process / std cells | `gf180mcuD` / `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V |
| Submission branch | `tt-submit-3x2` |
| Shuttle flow | Tiny Tapeout GF180MCU (CI pins `TinyTapeout/tt-gds-action@ttgf26c`) |
| Status | Hardened and signed off locally on `src/runs/signoff_3x2d` |

**Fabrication status:** this design has **not** been submitted for manufacture on tinytapeout.com and has **not** been fabricated. No fabricated silicon is claimed. The deliverables here are the hardened GDS/netlist of `signoff_3x2d` and this datasheet, prepared on branch `tt-submit-3x2` for a GF180MCU Tiny Tapeout submission.

---

*Figures and slack numbers in this datasheet are taken from the repository sign-off collateral: `src/runs/signoff_3x2d` (STA, physical), `docs/signoff.md`, `docs/info.md`, `info.yaml`, `src/config.json`, and the RTL (`src/project.v`, `src/dpd_s12.v`). Formal and GLS results are from `results/formal/` and `test/`.*
