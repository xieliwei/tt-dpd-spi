# MicroDPD 3x2

A 3-tap memory-polynomial predistorter for the Tiny Tapeout gf180mcuD shuttle, hardened in the real 3x2 tile (1075.76 µm by 325.36 µm).

The clock that is signed off is **30 ns (33.333 MHz)**. At II=8 that is **4.167 complex Msps**. A 50 MHz (20 ns) constraint does not close: the best 20 ns post-route setup on this RTL was −7.128 ns at `max_ss_125C_3v00`. 66 MHz is not a target.

Clock the host at or below 33.333 MHz, synchronous with SPI and the sample bus. Residual mode is the RF mode. Coefficients, residual/standalone, and the output shift are SPI registers and come up as 0. Reset also clears `dpd_en`, so samples pass through until the host enables the polynomial.

Measured host ACLR of a programmed coefficient set, not a netlist constant: +4.33 dB at PAC 0x1A shift 3, and +4.27 dB at PAC 0x1C shift 2.

See `docs/info.md` for the pin contract and register map. The post-route nine-corner table is in `docs/signoff.md` after the LibreLane run recorded there.
