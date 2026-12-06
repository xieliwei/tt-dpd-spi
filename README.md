# MicroDPD backup, 4x2

Backup tile for the Tiny Tapeout `gf180mcuD` shuttle. The submission size is the 3x2. This 4x2 build implements the same design and pin contract on a wider tile (1440.32 µm × 325.36 µm), hardened in `src/runs/signoff_place20`.

The maximum rated clock is **37.037 MHz (27.0 ns)**. At Q-to-Q spacing 8 (initiation interval 8) that is **4.630 complex Msps**. The 27 ns post-route STA has worst setup +1.882 ns at `max_ss_125C_3v00` and worst hold +0.348 ns at `min_ff_n40C_3v60`. The nine-corner table, the slew/cap/fanout counts, the physical checks, and the logic verification are in `docs/signoff.md`. The full datasheet is `docs/datasheet.md`.

Initiation interval is not a register. A complex sample is accepted on the Q strobe. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Spacings of 7 and 9–11 are not supported; spacing of 6 or fewer in a steady stream drops samples. There is no backpressure flag.

Residual mode emits the shifted polynomial (`ysat`). Standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). Coefficients, the mode, and the output shift are SPI registers and come up as 0. Reset clears `dpd_en`, so samples pass through until the host enables the polynomial. The `c5` (order-5) registers are read/write storage and are not connected to the polynomial in this revision. Keep SPI and the sample bus synchronous to `clk`.

Host-measured ACLR improvement of a programmed coefficient set: +4.33 dB at PAC 0x1A shift 3, and +4.27 dB at PAC 0x1C shift 2.

## Pins

`CLOCK_PORT` is `clk`.

| Port | Contract |
|---|---|
| `ui_in[7:0]` | signed sample byte |
| `uo_out[7:0]` | signed result byte |
| `uio_oe` | `8'b1100_0000` |
| `uio_in[5:0]` | `{mosi, sclk, cs_n, bypass, in_is_q, in_valid}` |
| `uio_out[7:6]` | `{out_is_q / spi_miso, out_valid}` |

See `docs/info.md` for the full pin contract and register map.
