# Tiny Tapeout submission

MicroDPD 3x2 is ready to submit. Everything up to the "On the Tiny Tapeout site" section is already done in this repository. The steps under that section are done by you, because they need the account that pays for the tile.

## What is being submitted

| Item | Value |
| --- | --- |
| Project title | MicroDPD 3x2 |
| Top module | `tt_um_xieliwei_microdpd` |
| Tile size | 3x2 |
| Repository | `github.com/xieliwei/tt-dpd-spi` |
| Branch | `tt-submit-3x2` |
| PDK / process | `gf180mcuD` (GlobalFoundries 180 nm MCU, 3.3 V) |
| Shuttle action tag | `TinyTapeout/tt-gds-action@ttgf26c` |
| Clock | 30 ns / 33.333 MHz (`info.yaml` `clock_hz` = 33333333) |

The workflows in `.github/workflows` pin `TinyTapeout/tt-gds-action@ttgf26c` and build with `--pdk gf180mcuD`. `ttgf26c` is the shuttle-flow action tag used by CI; the fabrication process is `gf180mcuD`.

## Rebuilding the datasheet PDF

```
python docs/build_datasheet.py
```

Requires `markdown-it-py` (`pip install markdown-it-py`) and Microsoft Edge (or Chromium on PATH).

## Before you submit

Check that the GitHub Actions on `tt-submit-3x2` are green:

- `gds` — harden with LibreLane, shuttle precheck, and gate-level test.
- `test` — cocotb RTL functional tests.
- `docs` — datasheet page build from `info.yaml` and `docs/info.md`.

(The `fpga` workflow is manual-dispatch only and is not required.)

## On the Tiny Tapeout site (your steps)

1. Sign in to [tinytapeout.com](https://tinytapeout.com) with the account that will pay for the tile.
2. Open the submission page for the active GF180MCU shuttle (the one matching the `ttgf26c` action tag).
3. Connect GitHub and select repository `xieliwei/tt-dpd-spi`, branch `tt-submit-3x2`.
4. Confirm the project reads as **MicroDPD 3x2**, top module `tt_um_xieliwei_microdpd`, tile **3x2**, from `info.yaml`.
5. Submit the project and complete payment for the 3x2 tile.
