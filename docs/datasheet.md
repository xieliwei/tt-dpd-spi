# MicroDPD — Digital Predistortion Coprocessor (4x2 backup)

**Part / top module:** `tt_um_xieliwei_microdpd`  ·  **Silicon ID:** architecture 2, version 1 (`STATUS = 0x21`)
**Process:** GlobalFoundries 180 nm MCU, `gf180mcuD` PDK  ·  **Standard cells:** `gf180mcu_fd_sc_mcu7t5v0` (7-track)  ·  **Supply:** 3.3 V nominal
**Form factor:** Tiny Tapeout 4x2 tile, 1440.32 µm × 325.36 µm  ·  **Product status:** backup tile (the submission size is the 3x2)
**Document revision:** A — 2026-12-05  ·  **Branch:** `tt-submit-4x2`

MicroDPD is a runtime-programmable 3-tap memory-polynomial digital predistortion (DPD) coprocessor for a transmit signal chain. It applies odd-order (1st and 3rd) predistortion to an already pulse-shaped complex sample stream and returns the predistorted stream. This 4x2 build implements the same memory-polynomial algorithm, SPI register map, and pin contract as the 3x2 submission, on a wider tile and signed off at a higher clock.

---

## 1. Features

- **3-tap memory polynomial**, odd orders 1 and 3, initiation interval 8.
- **Runtime-programmable over SPI:** all coefficients, mode select, and output shift.
- **Three operating modes:** bypass (latency-matched pass-through), residual (shifted polynomial), standalone (sample + truncated polynomial).
- **8-bit signed sample in / 8-bit signed sample out**, interleaved I then Q on a shared bus with valid and lane-select strobes.
- **SPI slave,** mode 0, 16-bit frames `{rw, addr[6:0], data[7:0]}`, MSB first, read-back on a shared MISO pin.
- **Transparent at reset:** DPD disabled, coefficients 0, shift 0; the block passes samples through (latency-matched) until the host enables it.
- **Maximum rated clock 37.037 MHz (period 27.0 ns);** 4.630 complex Msps at Q-to-Q spacing 8.
- **Single clock domain;** no on-chip analog. The host owns `clk`, the sample bus, and SPI.

---

## 2. Description

MicroDPD is a post-pulse-shaping coprocessor. In a typical transmitter the host FPGA or MCU keeps the baseband FIFO, the RRC pulse-shaping filter, the framing/packer, and the DAC interface. MicroDPD sits in the stream after pulse shaping and before the DAC: it reads the shaped complex samples, applies the memory-polynomial predistortion, and returns the predistorted complex samples to the host.

On-chip:

- A hardened 4x2 `gf180mcuD` macro (`tt_um_xieliwei_microdpd`) with a fixed pin contract and SPI register map.
- A programmable odd-order memory-polynomial engine (orders 1 and 3, 3 memory taps).
- A deterministic single-clock-domain datapath with a fixed sample-issue schedule.
- Latency-matched bypass.

In the host: pulse shaping, FIFO / rate buffering, framing, DAC, and the SPI master.

---

## 3. Operating conditions

Sign-off corners use the `gf180mcu_fd_sc_mcu7t5v0` libraries across three process/voltage/temperature points and their min/max RC variants.

| Parameter | Min | Typ | Max | Unit | Source |
| --- | ---: | ---: | ---: | --- | --- |
| Supply voltage `VDD` | 3.00 | 3.30 | 3.60 | V | STA corners (ss / tt / ff) |
| Junction temperature `Tj` | −40 | 25 | 125 | °C | STA corners (ff / tt / ss) |
| Clock frequency `clk` | 0 | — | 37.037 | MHz | `results/formal/sta_27ns.txt`, `info.yaml` `clock_hz` |
| Clock period | 27.0 | — | — | ns | 27 ns sign-off STA |

Process and library data used at sign-off:

| Item | Value |
| --- | --- |
| PDK | `gf180mcuD` (GlobalFoundries 180 nm MCU) |
| Standard-cell library | `gf180mcu_fd_sc_mcu7t5v0`, 7-track |
| Liberty time unit | 1 ns |
| Routing layers | Metal1–Metal4 (`RT_MAX_LAYER = Metal4`) |
| STA process corners | `tt_025C_3v30`, `ss_125C_3v00`, `ff_n40C_3v60` (min/max RC each) |
| Timing derate | ±5 % |
| Clock uncertainty | 0.25 ns |
| Clock transition | 0.15 ns |
| Max transition (design rule) | 3.0 ns |
| Max capacitance (design rule) | 0.200 pF |
| Max fanout (design rule) | 10 |
| Output pin load | 0.0729 pF |
| Input / output delay | 5.4 ns (20 % of period) |

Operation at or below 37.037 MHz is supported; a slower clock increases setup margin and preserves hold.

---

## 4. AC timing

### 4.1 Clock and nine-corner margins

Worst-slack post-route STA of the signed-off `src/runs/signoff_place20` layout (netlist plus extracted parasitics) at clock period 27.0 ns, nine corners, `gf180mcu_fd_sc_mcu7t5v0` (`results/formal/sta_27ns.txt`). Setup and hold slacks are positive at every corner.

| Corner | Hold slack (ns) | Setup slack (ns) |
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

Worst setup slack is **+1.882 ns** at `max_ss_125C_3v00`. Worst hold slack is **+0.348 ns** at `min_ff_n40C_3v60`.

### 4.2 Sample-bus spacing

The initiation interval is not a register. A complex sample is accepted on the Q strobe (`in_valid` high, `in_is_q` high) when a compute slot is free.

| Q-to-Q spacing (clocks) | Idle clocks between Q and next I | Supported |
| --- | --- | --- |
| exactly 8 | 6 | Yes |
| 12 or more | 10 or more | Yes |
| 7 | 5 | No |
| 9, 10, 11 | 7, 8, 9 | No |
| 6 or fewer (steady stream) | — | Drops samples |

There is no backpressure flag; the host holds spacing of exactly 8 or 12+ clocks and keeps the SPI and sample pins synchronous to `clk`.

### 4.3 SPI timing

- SPI mode 0: MOSI sampled on the SCLK rising edge; one 16-bit frame per chip-select-low burst, MSB first.
- Inputs are resynchronized to `clk`: 2-flop chip-select synchronizer, 3-flop SCLK synchronizer, 2-flop MOSI. A write commits on the 16th counted SCLK rise.
- On a read (`rw = 0`) the addressed register byte is shifted out on `uio[7]` (MISO) while `spi_cs_n` is low, MSB first.

---

## 5. Pinout

The block uses the standard Tiny Tapeout user interface. `uio_oe = 8'b1100_0000`: `uio[7:6]` are chip outputs, `uio[5:0]` are chip inputs.

| TT signal | Dir | Function |
| --- | --- | --- |
| `ui_in[7:0]` | in | Signed sample in (`ui_in[7]` = sign); I or Q per `in_is_q` |
| `uo_out[7:0]` | out | Signed sample out (`uo_out[7]` = sign) |
| `uio_in[0]` | in | `in_valid` |
| `uio_in[1]` | in | `in_is_q` (0 = I, 1 = Q) |
| `uio_in[2]` | in | `bypass` (1 = latency-matched pass-through) |
| `uio_in[3]` | in | `spi_cs_n` (active low) |
| `uio_in[4]` | in | `spi_sclk` (mode 0) |
| `uio_in[5]` | in | `spi_mosi` |
| `uio_out[6]` | out | `out_valid` |
| `uio_out[7]` | out | `out_is_q`, or `spi_miso` while `spi_cs_n` is low |
| `clk` | in | Operating clock, 27.0 ns / 37.037 MHz |
| `rst_n` | in | Active-low reset (internally de-glitched, 6-inversion delayed release) |
| `ena` | in | Tile enable (driven by the TT harness) |

---

## 6. Functional block overview

```
  Host FPGA / MCU                                   MicroDPD (4x2 tile)
  ---------------------------------------------     ---------------------------
  baseband -> FIFO -> RRC pulse shaper -----(I/Q)-->  3-tap memory polynomial
                                                      (orders 1 & 3, II = 8)
                                                             |
       DAC <- packer <-----------------------(I/Q)----------+
                       |                                 SPI <- control / coeffs / shift
                       v
                    PA / RF
```

The engine issues work on a fixed internal schedule; the complex sample is accepted on the Q strobe. Results return as I then Q on `uo_out` with `out_valid` / `out_is_q`.

---

## 7. Operating modes

Mode is selected by the `CTRL` register (`0x00`) and the `bypass` pin. The polynomial runs when `dpd_en` is set and `bypass` is low.

| Mode | Condition | Output |
| --- | --- | --- |
| Bypass | `bypass` pin = 1, or `dpd_en` = 0 | Sample, latency-matched |
| Standalone | `dpd_en` = 1, `residual_mode` = 0 | `sample + truncated polynomial` (`sat8_16(st)`) |
| Residual | `dpd_en` = 1, `residual_mode` = 1 | Shifted saturated polynomial (`ysat`), scaled by `out_shift` |

Reset defaults: `dpd_en = 0`, `residual_mode = 0`, `out_shift = 0`, all coefficients 0. The block powers up on the latency-matched pass-through path until the host writes `CTRL`.

---

## 8. SPI register map

Frame: `{rw, addr[6:0], data[7:0]}`, 16 bits, MSB first. `rw = 1` writes; `rw = 0` reads (data shifted out on `uio[7]` / MISO).

| Addr | Name | Reset | Access | Contents |
| --- | --- | --- | --- | --- |
| `0x00` | `CTRL` | `0x00` | R/W | `[0]` `dpd_en`, `[1]` `residual_mode`, `[2]` `flush` (write 1 to pulse; reads 0), `[5:4]` `out_shift` |
| `0x01` | `STATUS` | `0x21` | R | `[7:4]` architecture = 2, `[3:0]` version = 1 |
| `0x08`–`0x0D` | `c1[0..2]` | `0x00` | R/W | Order-1 taps; real (I) at even addr, imag (Q) at odd addr; tap index = (addr−0x08)/2 |
| `0x10`–`0x15` | `c3[0..2]` | `0x00` | R/W | Order-3 taps; real (I) at even addr, imag (Q) at odd addr; tap index = (addr−0x10)/2 |
| `0x18`–`0x1D` | `c5[0..2]` | `0x00` | R/W | Order-5 tap storage; read/write registers, reset 0; not connected to the datapath in this revision |

- **Coefficient format:** signed 8-bit Q2.6 (value = raw / 64; range −2.0 … +1.984375, step 2⁻⁶).
- **Address layout within a coefficient block:** `addr[0]` selects imag (1) vs real (0); `addr[2:1]` selects memory tap 0/1/2. Example: `0x10` = `c3_i[0]`, `0x11` = `c3_q[0]`, `0x12` = `c3_i[1]`.
- `flush` (`CTRL[2]`) clears the delay-line / tap memory for one cycle and reads back as 0.

---

## 9. Host programming sequence

1. **Reset.** Hold `rst_n` low ≥ 5 clocks, release. `CTRL` and all coefficient bytes read back 0; the block is transparent (standalone, DPD off).
2. **Load coefficients** over SPI (`rw = 1`): order-1 taps at `0x08`–`0x0D` and order-3 taps at `0x10`–`0x15`, real at even addresses, imag at odd, Q2.6 format.
3. **Select mode and shift.** Write `CTRL` with `dpd_en = 1`, `residual_mode` as desired, and `out_shift` in `[5:4]`.
4. **Stream samples.** Drive `ui_in` with the signed sample, assert `in_valid`, present I first (`in_is_q = 0`) then Q (`in_is_q = 1`), holding Q-to-Q spacing of exactly 8 or ≥ 12 clocks. Results return as I then Q on `uo_out` with `out_valid` / `out_is_q`.
5. **Read back (optional).** Issue a read frame (`rw = 0`) and sample `uio[7]` (MISO) while `spi_cs_n` is low.

**Worked example (also a regression test).** After reset, write `c3_i[0]` (`0x10`) = `64`, write `CTRL` = `0x01` (standalone, DPD on, shift 0), then stream `(I, Q) = (64, 0)` at legal spacing. The output is `(80, 0)`. Write `c3_i[0]` back to `0` and the same input returns `(64, 0)`.

---

## 10. Physical and electrical summary

| Item | Value | Source |
| --- | --- | --- |
| Die area | 1440.32 µm × 325.36 µm | `src/config.json` `DIE_AREA`, `final/metrics.json` |
| Standard-cell instances | 13,062 | `signoff_place20` `final/metrics.json` |
| Routing DRC errors | 0 | `signoff_place20` `route__drc_errors` |
| Magic DRC errors | 0 | `signoff_place20` `magic__drc_error__count` |
| LVS errors | 0 | `signoff_place20` `design__lvs_error__count` |
| Antenna violations | 0 nets, 0 pins | `signoff_place20` |
| Setup / hold slack (9 corners, 27 ns) | all positive | `results/formal/sta_27ns.txt` |

---

## 11. Verification

| Check | Result | Evidence |
| --- | --- | --- |
| cocotb functional, RTL | 2 / 2 PASS | `test/test_dpd.py` vs `models/clean50_golden.py` (`test/results.xml`) |
| cocotb functional, gate-level (GLS) | 2 / 2 PASS | icarus, PDK cells `-DFUNCTIONAL`, on `signoff_place20` `final/nl` (`results/formal/gls_4x2.log`) |
| Property proofs (Yosys SAT) | PASS | bypass, saturation of `(127, 127)`, and two SPI coefficient sets (`formal/prove_*_s12.log`) |

The two cocotb tests are `test_clean50_passthrough_and_c3` and `test_clean50_modes`. The golden reference (`models/clean50_golden.py`) is configured M = 3, order-5 term absent. The GLS run simulates the signed-off place-and-route netlist with the `gf180mcu_fd_sc_mcu7t5v0` cell models.

---

## 12. Measured performance

Host-measured ACLR improvement for one programmed coefficient set driving a power amplifier:

| Drive | Output shift | ACLR improvement |
| --- | --- | --- |
| PAC 0x1A | 3 | +4.33 dB |
| PAC 0x1C | 2 | +4.27 dB |

These are host measurements of a specific coefficient program on a specific PA drive.

---

## 13. Limitations

- **Max-transition:** 2688 slew violations at `max_ss_125C_3v00` against the 3.0 ns limit; worst 8.56 ns, within the ss liberty transition index (top 15.6 ns). 0 at the ff corners. 4 max-capacitance violations (vs 0.200 pF). 61 max-fanout violations (vs 10).
- **Equivalence scope:** logic equivalence (Yosys) proves 61 of 62 compare points; the open point is the reset-synchronizer flop `rst_ff`, which has no RTL initial value and is exercised by gate-level reset simulation. Exhaustive bit-level netlist equivalence is outside this scope.
- **Order-5 path:** `c5` registers (`0x18`–`0x1D`) are read/write storage only; they are not connected to the datapath in this revision.
- **Production carrier:** the production FPGA (QN48) carrier pin mapping is not finalized.
- **No backpressure:** sample spacing must follow §4.2.

---

## 14. Ordering / submission

| Item | Value |
| --- | --- |
| Project / top module | `tt_um_xieliwei_microdpd` |
| Tile | 4x2 (1440.32 µm × 325.36 µm) |
| Process / std cells | `gf180mcuD` / `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V |
| Branch | `tt-submit-4x2` |
| Shuttle flow | Tiny Tapeout GF180MCU (`TinyTapeout/tt-gds-action@ttgf26c`) |
| Product status | Backup tile; the submission size is the 3x2 |
| Fabrication status | Hardened and signed off locally (GDS + netlist, `signoff_place20`); not submitted for fabrication |

---

*Numbers in this datasheet are taken from the repository sign-off collateral: `src/runs/signoff_place20` (physical), `results/formal/sta_27ns.txt` (27 ns STA), `docs/signoff.md`, `docs/info.md`, `info.yaml`, `src/config.json`, the RTL (`src/project.v`, `src/dpd_s12.v`), and `results/formal/` and `test/`.*
