# MicroDPD 3x2

A runtime-programmable 3-tap memory-polynomial digital predistortion (DPD) coprocessor on one Tiny Tapeout `gf180mcuD` 3x2 tile (1075.76 µm × 325.36 µm). It applies odd-order (1st and 3rd) predistortion to an 8-bit signed complex sample stream and returns the predistorted stream. Coefficients, operating mode, and output shift are SPI registers.

## Clock and throughput

The rated clock is **30 ns / 33.333 MHz**. At Q-to-Q spacing 8 that is **4.167 complex Msps**. A host clocking at 32.000 MHz gets exactly 4.0 complex Msps at spacing 8. Any clock at or below the rated 33.333 MHz is legal; a slower clock preserves hold and adds setup margin.

Post-route STA on `src/signoff_30.sdc` (nine corners) meets setup and hold at every corner: worst setup +2.656 ns at `max_ss_125C_3v00`, worst hold +0.401 ns at `max_ff_n40C_3v60`. The nine-corner table, slew/capacitance/fanout counts, and the verification summary are in `docs/signoff.md`.

## Sample bus

A complex sample is accepted on the Q strobe (`in_valid` and `in_is_q` high) when a compute slot is free. Legal Q-to-Q spacing is exactly 8 clocks, or 12 or more. Spacing 7, 9, 10, and 11 is accepted by the RTL and then the shared issue path mixes two operands; spacing of 6 or fewer in a steady stream drops samples. There is no backpressure flag. Equivalently, six idle clocks between Q and the next I is spacing 8 (legal); seven to nine idle clocks are spacing 9–11 (illegal); ten or more idle clocks are legal.

## Modes and control

Residual mode emits the shifted saturated polynomial (`ysat`). Standalone mode emits the sample plus the truncated polynomial (`sat8_16` of `st`). Coefficients, the mode, and the output shift are SPI registers and reset to 0. Reset also clears `dpd_en`, so samples pass through (latency-matched) until the host enables the polynomial. Keep SPI and the sample bus synchronous to `clk`.

Host-measured ACLR improvement for a programmed coefficient set: about +4.33 dB at output shift 3 and +4.27 dB at output shift 2.

See `docs/info.md` for the pin contract and register map, `docs/datasheet.md` for the full datasheet, and `docs/signoff.md` for the sign-off data.
