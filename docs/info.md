## How it works

MicroDPD is a 3-tap memory polynomial (orders 1 and 3; the c5 registers read back and do not enter the polynomial) on a 3x2 gf180mcuD tile. One complex sample takes 8 clocks (II=8). The host presents I then Q on `ui_in[7:0]`, with `in_valid` high and `in_is_q` selecting the lane. The corrected sample comes back on `uo_out[7:0]` with `out_valid` / `out_is_q`.

Coefficients, residual versus standalone, and the output shift are SPI registers. Nothing is hardcoded from a PA training run. Reset clears `dpd_en`, residual mode, the output shift, and every coefficient. With `dpd_en` clear, samples take the latency-matched pass-through path. The host turns the polynomial on by writing CTRL with bit 0 set. The bypass pin, held 0 in normal use, forces that same pass-through path.

Residual mode is the useful RF mode: the polynomial is the complex correction added to the sample. Standalone mode emits the polynomial output itself.

The sign-off clock is 30 ns (33.333 MHz). Complex throughput is 33.333/8 = 4.167 Msps, which covers a 4.0 complex Msps radio slot. A 20 ns (50 MHz) constraint does not close on gf180mcuD at 3.3 V. Do not clock this block at 50 MHz or 66 MHz.

The host must supply `clk` at or below 33.333 MHz and keep the SPI and sample pins synchronous to that clock. A new complex sample may start every 8 clocks: I, Q, then at least six idle clocks.

Host ACLR of the runtime program, not a constant in the netlist: about +4.33 dB at PAC 0x1A with shift 3, and about +4.27 dB at PAC 0x1C with shift 2.

## How to test

Drive the pin contract below. After reset, CTRL and the coefficient bytes read as 0. Program `c3_i[0]` (address 0x10) to 64, set CTRL to 0x01, and stream (I,Q) = (64,0). The sample out is (80,0). Write `c3_i[0]` back to 0 and the same sample returns (64,0).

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
| clk | in | CLOCK_PORT, 30 ns sign-off |

## SPI map

| Addr | Name | Reset | Contents |
| --- | --- | --- | --- |
| 0x00 | CTRL | 0x00 | [0] dpd_en, [1] residual_mode, [2] flush (write 1 pulses), [5:4] out_shift |
| 0x01 | STATUS | 0x21 | [7:4] architecture 2, [3:0] version 1 |
| 0x08..0x0D | c1[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x10..0x15 | c3[0..2] | 0 | real at even addresses, imag at odd. Q2.6 |
| 0x18..0x1D | c5[0..2] | 0 | stored and read back; not used by the polynomial |
