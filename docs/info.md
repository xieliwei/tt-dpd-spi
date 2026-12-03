<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

Backup 4x2 memory-polynomial predistorter. It is not the tile that will be ordered.

The sign-off clock is 37.037 MHz (27 ns). The initiation interval is 8 clocks, which is 4.630 million complex samples per second. Coefficients, residual versus standalone, and the output shift are SPI registers. Reset leaves bypass off, every coefficient at 0, and the shift at 0.

`ui_in[7:0]` is the signed sample. `uo_out[7:0]` is the signed result. `uio_oe` is `8'b1100_0000`. `uio_in[5:0]` is `{mosi, sclk, cs_n, bypass, in_is_q, in_valid}`. `uio_out[7:6]` is `{out_is_q/spi_miso, out_valid}`. The clock port is `clk`.

## How to test

Program a coefficient over SPI, then stream I and Q bytes with `in_valid`. With `c3 = 64`, the sample `(64, 0)` comes back as `(80, 0)`. Writing that coefficient back to 0 returns `(64, 0)`. With every coefficient at 0 the sample is copied through after the pipeline latency. `bypass` forces that copy even when a polynomial is programmed.

## External hardware

None. The SPI master and the I/Q sample source are outside the tile.
