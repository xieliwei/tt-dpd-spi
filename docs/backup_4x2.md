# 4x2 backup

Backup tile. The submission size is the 3x2. This 4x2 build implements the same design on a wider tile, signed off at 27.0 ns (37.037 MHz).

- Datasheet: `docs/datasheet.md` (and `docs/datasheet.pdf`).
- Measured sign-off (nine corners, slew/cap/fanout, physical, logic): `docs/signoff.md`.
- Pin contract and SPI register map: `docs/info.md`.

Hardened in `src/runs/signoff_place20`. The 27 ns STA is `results/formal/sta_27ns.txt`.
