# MicroDPD 3x2

A 3-tap memory-polynomial predistorter for the Tiny Tapeout gf180mcuD shuttle, hardened in the real 3x2 tile (1075.76 µm by 325.36 µm).

The operating clock stays **30 ns / 33333333 Hz**. At Q-to-Q spacing 8 that is **4.167 complex Msps**. Any clock at or below that is legal: slower clocks keep hold and add setup margin. The post-route STA on `src/runs/signoff_3x2d` that read `src/signoff_30.sdc` has +2.656 ns setup at `max_ss_125C_3v00` (required 33.775 ns) and worst hold +0.401 ns. `clock.rpt` fmax at `max_ss` is 36.57 MHz (`period_min` 27.34 ns). That zero-slack number is not the host clock. 50 MHz is not claimed. 66 MHz is not a target. Max-slew at `max_ss` is still 146 violations, so this is not a clean sign-off. `src/runs/signoff_3x2d/final/sdc` is still the 20 ns place-and-route constraint and is not the sign-off clock. The nine-corner table, the slew counts, and the equivalence count are in `docs/signoff.md`.

Initiation interval is not a register. A complex sample is accepted on the Q strobe. Legal Q-to-Q spacing is exactly 8 clocks, or 12 clocks or more. Spacing 7, 9, 10, and 11 is accepted by the RTL and then the shared issue OR mixes two operands. Spacing of 6 or less in a steady stream drops samples. There is no backpressure flag. Six idle clocks between Q and the next I is spacing 8 and is legal. Seven, eight, or nine idle clocks are spacing 9, 10, 11 and are illegal. Ten or more idle clocks are legal.

Residual mode emits the shifted polynomial (`ysat`). Standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). The golden agrees with the RTL. Coefficients, the mode, and the output shift are SPI registers and come up as 0. Reset also clears `dpd_en`, so samples pass through until the host enables the polynomial. Keep SPI and the sample bus synchronous to `clk`.

Measured host ACLR of a programmed coefficient set, not a netlist constant: +4.33 dB at PAC 0x1A shift 3, and +4.27 dB at PAC 0x1C shift 2.

See `docs/info.md` for the pin contract and register map. The post-route nine-corner table is in `docs/signoff.md` after the LibreLane run recorded there.
