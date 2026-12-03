## How it works

MicroDPD is a 3-tap memory polynomial (orders 1 and 3; the c5 registers read back and do not enter the polynomial) on a 3x2 gf180mcuD tile. The host presents I then Q on `ui_in[7:0]`, with `in_valid` high and `in_is_q` selecting the lane. The result comes back on `uo_out[7:0]` with `out_valid` / `out_is_q`.

Initiation interval is not a register. A complex sample is accepted on the Q strobe (`in_valid` high and `in_is_q` high) when a compute slot is free. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Spacing 7, 9, 10, and 11 is accepted by the RTL and then the shared issue OR mixes two operands. Spacing of 6 or less in a steady stream drops samples. There is no backpressure flag.

Six idle clocks between Q and the next I is spacing 8 and is legal. Seven, eight, or nine idle clocks are spacing 9, 10, 11 and are illegal. Ten or more idle clocks are legal.

Coefficients, residual versus standalone, and the output shift are SPI registers. Nothing is hardcoded from a PA training run. Reset clears `dpd_en`, residual mode, the output shift, and every coefficient, which leaves standalone mode. With `dpd_en` clear, samples take the latency-matched pass-through path. The host turns the polynomial on by writing CTRL with bit 0 set. The bypass pin, held 0 in normal use, forces that same pass-through path.

Residual mode (CTRL bit 1 set) emits the shifted polynomial (`ysat`). Standalone mode (CTRL bit 1 clear) emits the sample plus the truncated polynomial (`sat8_16` of `st`). `models/mp_dpd_golden.py` agrees with the RTL on that split.

The operating clock stays 30 ns / 33333333 Hz. At spacing 8 that is 4.167 complex Msps, which covers a 4.0 complex Msps radio slot. Any clock at or below this clock is legal. Slower clocks keep hold and add setup margin. The post-route STA on `src/runs/signoff_3x2d` that read `src/signoff_30.sdc` has +2.656 ns setup at `max_ss_125C_3v00` (capture edge 30.000 ns, required 33.775 ns) and worst hold +0.401 ns. `clock.rpt` fmax at that corner is 36.57 MHz (`period_min` 27.34 ns). That is the zero-slack number, not the operating clock. Do not clock this block at 36.57 MHz. 50 MHz is not claimed, and 66 MHz is not a target. Max-slew at that corner is still 146 violations (worst 6.609 ns), so those slacks are not a clean liberty-table sign-off. `src/runs/signoff_3x2d/final/sdc` is still the 20 ns place-and-route constraint. That file is not the sign-off clock. The nine-corner table is in `docs/signoff.md`.

The host must keep the SPI and sample pins synchronous to `clk`.

Host ACLR of the runtime program, not a constant in the netlist: about +4.33 dB at PAC 0x1A with shift 3, and about +4.27 dB at PAC 0x1C with shift 2.

## How to test

Drive the pin contract below. After reset, CTRL and the coefficient bytes read as 0. Program `c3_i[0]` (address 0x10) to 64, set CTRL to 0x01 (standalone, shift 0), and stream (I,Q) = (64,0) at Q-to-Q spacing 8, or at spacing 12 or more. The sample out is (80,0). Write `c3_i[0]` back to 0 and the same sample returns (64,0).

SPI is mode 0, 16-bit frames `{rw, addr[6:0], data[7:0]}`, MSB first. `rw=1` writes. `rw=0` reads, and `uio[7]` is MISO while `spi_cs_n` is low.

## External hardware

The host is an FPGA or microcontroller that owns `clk`, the sample bus, and SPI. No on-chip analog pin is used. The 3x2 digital block is powered from the Tiny Tapeout gf180mcuD 3.3 V rails.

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
| clk | in | operating clock 30 ns / 33333333 Hz; slower is legal |

## SPI map

| Addr | Name | Reset | Contents |
| --- | --- | --- | --- |
| 0x00 | CTRL | 0x00 | [0] dpd_en, [1] residual_mode, [2] flush (write 1 pulses), [5:4] out_shift |
| 0x01 | STATUS | 0x21 | [7:4] architecture 2, [3:0] version 1 |
| 0x08..0x0D | c1[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x10..0x15 | c3[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x18..0x1D | c5[0..2] | 0 | stored and read back; not used by the polynomial |
