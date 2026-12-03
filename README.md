# MicroDPD backup, 4x2

This branch is the backup tile. It is not the design that will be ordered. The paid tile is the 3x2 submission. The gain of this 4x2 over that 3x2 was too small to pay for.

The RTL is the source that was synthesized for `option_50mhz_f`. Later edits of that file timed worse and are not on this branch. The sign-off clock is **37.037 MHz** (`CLOCK_PERIOD` 27 ns). This part does not meet 50 MHz. 39.8 MHz was only the zero-slack edge of the old 20 ns run, with no margin.

Initiation interval is 8 clocks. At 37.037 MHz that is **4.630 complex Msps**.

## Pins

`CLOCK_PORT` is `clk`.

| Port | Contract |
|---|---|
| `ui_in[7:0]` | signed sample byte |
| `uo_out[7:0]` | signed result byte |
| `uio_oe` | `8'b1100_0000` |
| `uio_in[5:0]` | `{mosi, sclk, cs_n, bypass, in_is_q, in_valid}` |
| `uio_out[7:6]` | `{out_is_q / spi_miso, out_valid}` |

Reset clears bypass, every coefficient, and the output shift. Coefficients, residual versus standalone, and the shift are SPI registers. Nothing in the netlist is a trained coefficient.

The fixed-point model is `models/clean50_golden.py`. Cocotb checks it, including `(64, 0)` with `c3 = 64` becoming `(80, 0)`, and `c3 = 0` returning `(64, 0)`.

Sign-off numbers from the LibreLane run are in `docs/backup_4x2.md`.
