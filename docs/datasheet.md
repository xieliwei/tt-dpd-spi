# MicroDPD — Digital Predistortion Coprocessor (3x2)

**Part / top module:** `tt_um_xieliwei_microdpd`  ·  **Silicon ID:** architecture 2, version 1 (`STATUS = 0x21`)
**Process:** GlobalFoundries 180 nm MCU, `gf180mcuD` PDK  ·  **Standard cells:** `gf180mcu_fd_sc_mcu7t5v0` (7-track)  ·  **Supply:** 3.3 V nominal
**Form factor:** Tiny Tapeout 3x2 tile, 1075.76 µm × 325.36 µm  ·  **Product status:** submission size
**Document date:** 2026-12-05

MicroDPD is a runtime-programmable 3-tap memory-polynomial digital predistortion (DPD) coprocessor for a transmit signal chain. It applies odd-order (1st and 3rd) predistortion to an already pulse-shaped complex sample stream and returns the predistorted stream, within one Tiny Tapeout 3x2 tile. Every coefficient, the operating mode, and the output shift are SPI registers.

---

## 1. Features

- **3-tap memory polynomial**, odd orders 1 and 3, initiation interval 8.
- **Runtime-programmable over SPI:** all coefficients, mode select, and output shift.
- **Three operating modes:** bypass (latency-matched pass-through), residual (shifted polynomial), standalone (sample + truncated polynomial).
- **8-bit signed sample in / 8-bit signed sample out**, interleaved I then Q on a shared bus with valid and lane-select strobes.
- **SPI slave,** mode 0, 16-bit frames `{rw, addr[6:0], data[7:0]}`, MSB first, read-back on a shared MISO pin.
- **Transparent at reset:** DPD disabled, coefficients 0, shift 0; the block passes samples through (latency-matched) until the host enables it.
- **Maximum rated clock 33.333 MHz (period 30.0 ns);** 4.167 complex Msps at Q-to-Q spacing 8.
- **Single clock domain;** no on-chip analog. The host owns `clk`, the sample bus, and SPI.

---

## 2. Description

MicroDPD is a predistortion coprocessor that sits in a transmit sample path. A generic FPGA or MCU host provides the pulse-shaped complex baseband stream and the SPI control; MicroDPD applies the memory-polynomial predistortion and returns the predistorted complex samples. Predistortion linearizes a downstream power amplifier.

On-chip:

- A hardened 3x2 `gf180mcuD` macro (`tt_um_xieliwei_microdpd`) with a fixed pin contract and SPI register map.
- A programmable odd-order memory-polynomial engine (orders 1 and 3, 3 memory taps).
- A deterministic single-clock-domain datapath with a fixed sample-issue schedule.
- Latency-matched bypass.

In the host: the sample source and buffering, the SPI master, and the rest of the signal chain.

---

## 3. Operating conditions

Sign-off corners use the `gf180mcu_fd_sc_mcu7t5v0` libraries across three process/voltage/temperature points and their min/max RC variants.

| Parameter | Min | Typ | Max | Unit | Source |
| --- | ---: | ---: | ---: | --- | --- |
| Supply voltage `VDD` | 3.00 | 3.30 | 3.60 | V | STA corners (ss / tt / ff) |
| Junction temperature `Tj` | −40 | 25 | 125 | °C | STA corners (ff / tt / ss) |
| Clock frequency `clk` | 0 | — | 33.333 | MHz | `signoff_30.sdc`, `info.yaml` `clock_hz` |
| Clock period | 30.0 | — | — | ns | `CLOCK_PERIOD = 30` |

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
| Input / output delay | 6.0 ns (20 % of period) |

Operation at or below the rated 33.333 MHz is supported; a slower clock increases setup margin and preserves hold. A host clock of 32.000 MHz yields exactly 4.0 complex Msps at Q-to-Q spacing 8.

---

## 4. AC timing

### 4.1 Clock and nine-corner margins

Worst-slack post-route STA on `src/runs/signoff_3x2d` (`56-openroad-stapostpnr`), nine corners, `gf180mcu_fd_sc_mcu7t5v0`, clock period 30.0 ns. Setup and hold violation counts are 0 at every corner.

| Corner | Hold slack (ns) | Setup slack (ns) |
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

Worst setup slack is **+2.656 ns** at `max_ss_125C_3v00` (capture edge 30.000 ns, data required 33.775 ns). Worst hold slack is **+0.401 ns** at `max_ff_n40C_3v60`.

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
| `clk` | in | Operating clock, 30.0 ns / 33.333 MHz |
| `rst_n` | in | Active-low reset (internally de-glitched, 6-inversion delayed release) |
| `ena` | in | Tile enable (driven by the TT harness) |

---

## 6. Functional block overview

```
  Generic FPGA / MCU host                      MicroDPD (3x2 tile)
  --------------------------                   ------------------------------
  complex baseband  ----------(I/Q 8-bit)-->   3-tap memory polynomial
                                               (odd orders 1 & 3, II = 8)
  control / coeffs  ----------(SPI)-------->   SPI register file
  predistorted I/Q  <---------(I/Q 8-bit)---   saturate / shift / bypass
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
| Die area | 1075.76 µm × 325.36 µm | `src/config.json` `DIE_AREA`, `final/metrics.json` |
| Standard-cell instances | 12,169 | `signoff_3x2d` `final/metrics.json` |
| Routing DRC errors | 0 | `signoff_3x2d` `route__drc_errors` |
| Magic DRC errors | 0 | `signoff_3x2d` `magic__drc_error__count` |
| LVS errors | 0 | `signoff_3x2d` `design__lvs_error__count` |
| Antenna violations | 0 nets, 0 pins | `signoff_3x2d` |
| Setup / hold violations (9 corners) | 0 / 0 | `56-openroad-stapostpnr` |

---

## 11. Verification

| Check | Result | Evidence |
| --- | --- | --- |
| cocotb functional, RTL | 5 / 5 PASS | `test/test_mp.py` vs `models/mp_dpd_golden.py` |
| cocotb functional, gate-level (GLS) | 5 / 5 PASS | icarus; `test/gate_level_netlist.v` SHA-256-identical to the signed-off `final/nl` |
| Pin-observable formal equivalence incl. `uio_oe` | PASS through cycle 40 | `formal/pin_oe_sat40.ys` — `uo_out`, `uio_out`, `uio_oe` equal for every length-40 input sequence from reset |
| RTL assertion proofs (bypass, saturation, two-sample) | PASS | `formal/prove_byp_s12.ys`, `prove_sat_s12.ys`, `prove_two_s12.ys` (`sat -prove-asserts`) |

The five cocotb tests are `test_mp_core_full`, `test_mp_back_to_back_ii8`, `test_reset_defaults_and_c3_64`, `test_mp_residual_ii8_shift0_and_shift3` (residual mode bit-exact at spacing 8 for output shift 0 and 3), and `test_two_programs_back_to_back_spi` (two full SPI coefficient programs with back-to-back writes and long sample streams, past the single 16-bit-write formal bound). The golden reference is configured M = 3, `FRAC_BITS = 2`, order-5 term absent. The GLS netlist is byte-for-byte the signed-off netlist. The pin-observable proof covers reset plus one full 16-bit SPI write (16th SCLK rise at cycle 32), real flop power-on 0, no `1'x` nodes.

---

## 12. Measured performance

Host-measured ACLR improvement for one programmed coefficient set:

| Output shift | ACLR improvement |
| --- | ---: |
| 3 | +4.33 dB |
| 2 | +4.27 dB |

These are host measurements of a specific coefficient program, not a netlist constant.

---

## 13. Limitations

- **Max-transition:** 146 slew violations remain at `max_ss_125C_3v00` against the 3.0 ns limit; worst 6.61 ns, within the ss liberty transition index (top 15.6 ns). 0 at the ff and min_tt corners. 1 max-capacitance violation (0.297 pF on a signal buffer vs 0.200 pF limit). 0 max-fanout.
- **Equivalence scope:** verification is by simulation (cocotb on RTL and the signed-off gate netlist) and bounded formal pin-equivalence through cycle 40; exhaustive bit-level netlist equivalence is outside this scope.
- **Order-5 path:** `c5` registers (`0x18`–`0x1D`) are read/write storage only; they are not connected to the datapath in this revision.
- **No backpressure:** sample spacing must follow §4.2.

---

## 14. Ordering / submission

| Item | Value |
| --- | --- |
| Project / top module | `tt_um_xieliwei_microdpd` |
| Tile | 3x2 (1075.76 µm × 325.36 µm) |
| Process / std cells | `gf180mcuD` / `gf180mcu_fd_sc_mcu7t5v0`, 3.3 V |
| Submission branch | `tt-submit-3x2` |
| Shuttle flow | Tiny Tapeout GF180MCU (`TinyTapeout/tt-gds-action@ttgf26c`) |
| Fabrication status | Hardened and signed off locally (GDS + netlist, `signoff_3x2d`); not yet submitted for fabrication |

---

*Numbers in this datasheet are taken from the repository sign-off collateral: `src/runs/signoff_3x2d` (STA, physical), `docs/signoff.md`, `docs/info.md`, `info.yaml`, `src/config.json`, the RTL (`src/project.v`, `src/dpd_s12.v`), `formal/`, and `test/`.*
