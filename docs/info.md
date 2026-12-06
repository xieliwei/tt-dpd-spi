<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

MicroDPD is a 3-tap memory polynomial (orders 1 and 3) on a 4x2 `gf180mcuD` tile. It implements the same algorithm and interface as the 3x2 submission; this 4x2 build is a backup signed off at a higher clock. The host presents I then Q on `ui_in[7:0]`, with `in_valid` high and `in_is_q` selecting the lane. The result returns on `uo_out[7:0]` with `out_valid` / `out_is_q`. The `c5` registers (order 5) are read/write storage and reset to 0; they are not connected to the polynomial in this revision.

The maximum rated clock is **37.037 MHz (27.0 ns)**. The initiation interval is 8 clocks, which is **4.630 complex Msps** at Q-to-Q spacing 8. Operation at or below this clock is supported; a slower clock adds setup margin and preserves hold. The 27 ns post-route STA of `src/runs/signoff_place20` has worst setup +1.882 ns at `max_ss_125C_3v00` and worst hold +0.348 ns at `min_ff_n40C_3v60` (`results/formal/sta_27ns.txt`). The nine-corner table is in `docs/signoff.md`.

Initiation interval is not a register. A complex sample is accepted on the Q strobe (`in_valid` high and `in_is_q` high) when a compute slot is free. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Six idle clocks between Q and the next I is spacing 8. Ten or more idle clocks is spacing 12 or more. Spacings of 7 and 9–11 are not supported; spacing of 6 or fewer in a steady stream drops samples. There is no backpressure flag.

Coefficients, residual versus standalone, and the output shift are SPI registers and reset to 0. With `dpd_en` clear, samples take the latency-matched pass-through path; the host enables the polynomial by writing `CTRL` with bit 0 set. The `bypass` pin forces that same pass-through path. Residual mode (`CTRL` bit 1 set) emits the shifted polynomial (`ysat`). Standalone mode (`CTRL` bit 1 clear) emits the sample plus the truncated polynomial (`sat8_16` of `st`). `models/clean50_golden.py` agrees with the RTL.

The host keeps the SPI and sample pins synchronous to `clk`.

Host-measured ACLR improvement of a programmed coefficient set: +4.33 dB at PAC 0x1A with output shift 3, and +4.27 dB at PAC 0x1C with output shift 2.

## How to test

After reset, `CTRL` and the coefficient bytes read as 0. Program `c3_i[0]` (address 0x10) to 64, set `CTRL` to 0x01 (standalone, shift 0), and stream `(I, Q) = (64, 0)` at Q-to-Q spacing 8, or at spacing 12 or more. The sample out is `(80, 0)`. Write `c3_i[0]` back to 0 and the same sample returns `(64, 0)`.

SPI is mode 0, 16-bit frames `{rw, addr[6:0], data[7:0]}`, MSB first. `rw = 1` writes. `rw = 0` reads, and `uio[7]` is MISO while `spi_cs_n` is low.

## External hardware

The host is an FPGA or microcontroller that owns `clk`, the sample bus, and SPI. No on-chip analog pin is used. The 4x2 digital block is powered from the Tiny Tapeout `gf180mcuD` 3.3 V rails.

## Pin contract

`uio_oe` is `8'b1100_0000`.

| Pin | Direction | Signal |
| --- | --- | --- |
| ui[7:0] | in | signed sample in |
| uo[7:0] | out | signed sample out |
| uio[0] | in | in_valid |
| uio[1] | in | in_is_q (0=I, 1=Q) |
| uio[2] | in | bypass |
| uio[3] | in | spi_cs_n |
| uio[4] | in | spi_sclk |
| uio[5] | in | spi_mosi |
| uio[6] | out | out_valid |
| uio[7] | out | out_is_q, or spi_miso while cs_n is low |
| clk | in | operating clock 27.0 ns / 37.037 MHz |

## SPI map

| Addr | Name | Reset | Contents |
| --- | --- | --- | --- |
| 0x00 | CTRL | 0x00 | [0] dpd_en, [1] residual_mode, [2] flush (write 1 pulses), [5:4] out_shift |
| 0x01 | STATUS | 0x21 | [7:4] architecture 2, [3:0] version 1 |
| 0x08..0x0D | c1[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x10..0x15 | c3[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x18..0x1D | c5[0..2] | 0 | read/write storage; not connected to the polynomial |
