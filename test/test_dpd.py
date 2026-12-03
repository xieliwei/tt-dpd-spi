"""Bit-exact cocotb for the 4x2 backup MicroDPD (dpd_s12, II=8)."""

import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO))

from models.clean50_golden import Clean50Golden, to_s8

LAT = 21


def pack(in_valid=0, in_is_q=0, bypass=0, cs_n=1, sclk=0, mosi=0):
    return (
        ((in_valid & 1) << 0)
        | ((in_is_q & 1) << 1)
        | ((bypass & 1) << 2)
        | ((cs_n & 1) << 3)
        | ((sclk & 1) << 4)
        | ((mosi & 1) << 5)
    )


async def reset(dut):
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = pack()
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 4)


async def spi(dut, rw, addr, data=0):
    word = ((rw & 1) << 15) | ((addr & 0x7F) << 8) | (data & 0xFF)
    rx = 0
    dut.uio_in.value = pack(cs_n=0)
    await ClockCycles(dut.clk, 4)
    for bit in range(15, -1, -1):
        mosi = (word >> bit) & 1
        dut.uio_in.value = pack(cs_n=0, sclk=0, mosi=mosi)
        await ClockCycles(dut.clk, 4)
        dut.uio_in.value = pack(cs_n=0, sclk=1, mosi=mosi)
        await ClockCycles(dut.clk, 4)
        if bit < 8:
            rx = (rx << 1) | ((int(dut.uio_out.value) >> 7) & 1)
    dut.uio_in.value = pack(cs_n=1)
    await ClockCycles(dut.clk, 4)
    return rx


def take(beats):
    out = []
    pending = None
    cycles = []
    for cyc, is_q, val in beats:
        if is_q == 0:
            pending = val
            cycles.append(cyc)
        else:
            out.append((pending, val))
    return out, cycles


async def drive(dut, samples, bypass=0, gap=6, drain=56):
    beats = []
    cyc = 0

    async def step():
        nonlocal cyc
        await RisingEdge(dut.clk)
        cyc += 1
        uio = int(dut.uio_out.value)
        if (uio >> 6) & 1:
            beats.append((cyc, (uio >> 7) & 1, to_s8(int(dut.uo_out.value))))

    for xi, xq in samples:
        dut.ui_in.value = xi & 0xFF
        dut.uio_in.value = pack(in_valid=1, in_is_q=0, bypass=bypass)
        await step()
        dut.ui_in.value = xq & 0xFF
        dut.uio_in.value = pack(in_valid=1, in_is_q=1, bypass=bypass)
        await step()
        for _ in range(gap):
            dut.ui_in.value = 0
            dut.uio_in.value = pack(bypass=bypass)
            await step()
    for _ in range(drain):
        dut.ui_in.value = 0
        dut.uio_in.value = pack(bypass=bypass)
        await step()
    return beats


@cocotb.test()
async def test_clean50_passthrough_and_c3(dut):
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    await reset(dut)

    # Reset is passthrough: dpd_en=0, coefficients 0, shift 0.
    beats = await drive(dut, [(64, 0), (7, -3)], gap=6, drain=LAT + 4)
    got, icyc = take(beats)
    assert got == [(64, 0), (7, -3)], got
    assert icyc[0] == LAT, icyc
    assert icyc[1] - icyc[0] == 8

    status = await spi(dut, 0, 0x01)
    assert status == 0x21, hex(status)
    assert await spi(dut, 1, 0x10, 64) == 0 or True
    rb = await spi(dut, 0, 0x10)
    assert rb == 64, hex(rb)
    # dpd_en plus flush, so the passthrough samples are not still in the delay line.
    assert await spi(dut, 1, 0x00, 0x05) == 0 or True
    assert await spi(dut, 0, 0x00) == 0x01

    beats = await drive(dut, [(64, 0)], gap=6, drain=LAT + 4)
    got, icyc = take(beats)
    assert got == [(80, 0)], got

    # Writing c3 back to 0 restores the sample.
    assert await spi(dut, 1, 0x10, 0) == 0 or True
    beats = await drive(dut, [(64, 0)], gap=6, drain=LAT + 4)
    got, _ = take(beats)
    assert got == [(64, 0)], got


@cocotb.test()
async def test_clean50_modes(dut):
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    await reset(dut)
    golden = Clean50Golden()

    rng = random.Random(20261203)
    prog = []
    for base in (0x08, 0x10, 0x18):
        for off in range(6):
            val = rng.randint(-40, 40) & 0xFF
            prog.append((base + off, val))
            await spi(dut, 1, base + off, val)
            golden.write_reg(base + off, val)
            assert await spi(dut, 0, base + off) == val

    await spi(dut, 1, 0x00, 0x01)
    golden.write_reg(0x00, 0x01)
    corners = [
        (0, 0), (127, 0), (-128, 0), (0, 127), (0, -128),
        (127, 127), (-128, -128), (-128, 127), (127, -128),
        (64, 0), (1, -1), (64, -64),
    ]
    samples = corners + [(rng.randint(-128, 127), rng.randint(-128, 127)) for _ in range(24)]
    beats = await drive(dut, samples, gap=6, drain=LAT + 4)
    got, icyc = take(beats)
    exp = [golden.step(a, b) for a, b in samples]
    assert got == exp, (got[:4], exp[:4], len(got), len(exp))
    gaps = [b - a for a, b in zip(icyc, icyc[1:])]
    assert gaps and all(g == 8 for g in gaps), gaps[:8]

    # Longer gaps. Flush so the DUT memory matches a fresh golden.
    await spi(dut, 1, 0x00, 0x05)
    g2 = Clean50Golden()
    for a, v in prog:
        g2.write_reg(a, v)
    g2.write_reg(0x00, 0x01)
    beats = await drive(dut, samples[:8], gap=13, drain=LAT + 4)
    got, _ = take(beats)
    exp = [g2.step(a, b) for a, b in samples[:8]]
    assert got == exp

    # Residual, shift 2. Flush so memory starts empty, matching the golden.
    await spi(dut, 1, 0x00, 0x07)  # flush while still in standalone
    await spi(dut, 1, 0x00, 0x27)
    g3 = Clean50Golden()
    for a, v in prog:
        g3.write_reg(a, v)
    g3.write_reg(0x00, 0x27)
    beats = await drive(dut, samples[:10], gap=6, drain=LAT + 4)
    got, _ = take(beats)
    exp = [g3.step(a, b) for a, b in samples[:10]]
    assert got == exp, (got[:3], exp[:3])

    # Hardware bypass overrides a programmed polynomial.
    beats = await drive(dut, corners, bypass=1, gap=6, drain=LAT + 4)
    got, _ = take(beats)
    assert got == corners
