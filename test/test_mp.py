"""cocotb verification for the MicroDPD memory-polynomial core (M=3)."""

import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from models.mp_dpd_golden import MpDpdGolden, _to_s8

M_TAPS = int(os.environ.get("MP_TAPS", "3"))
ARCH_ID = 3 if M_TAPS == 4 else 2
GAP_CYCLES = 4 * M_TAPS + 2  # Ensure FSM completes before next sample


def _pack_uio(in_valid=0, in_is_q=0, bypass=0, cs_n=1, sclk=0, mosi=0) -> int:
    return (
        ((in_valid & 1) << 0)
        | ((in_is_q & 1) << 1)
        | ((bypass & 1) << 2)
        | ((cs_n & 1) << 3)
        | ((sclk & 1) << 4)
        | ((mosi & 1) << 5)
    )


async def reset_dut(dut):
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = _pack_uio(cs_n=1)
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)


async def spi_transfer(dut, rw: int, addr: int, data: int = 0) -> int:
    word = ((rw & 1) << 15) | ((addr & 0x7F) << 8) | (data & 0xFF)
    rx_byte = 0
    dut.uio_in.value = _pack_uio(cs_n=0, sclk=0, mosi=0)
    await ClockCycles(dut.clk, 4)
    for bit_idx in range(15, -1, -1):
        mosi = (word >> bit_idx) & 1
        dut.uio_in.value = _pack_uio(cs_n=0, sclk=0, mosi=mosi)
        await ClockCycles(dut.clk, 4)
        dut.uio_in.value = _pack_uio(cs_n=0, sclk=1, mosi=mosi)
        await ClockCycles(dut.clk, 4)
        if bit_idx < 8:
            miso = (int(dut.uio_out.value) >> 7) & 1
            rx_byte = (rx_byte << 1) | miso
    dut.uio_in.value = _pack_uio(cs_n=0, sclk=0, mosi=0)
    await ClockCycles(dut.clk, 4)
    dut.uio_in.value = _pack_uio(cs_n=1, sclk=0, mosi=0)
    await ClockCycles(dut.clk, 4)
    return rx_byte


async def stream_samples(dut, samples, bypass_pin: int = 0, gap_cycles: int = GAP_CYCLES, drain: int = 48):
    outputs = []
    i_cycles = []
    pending_i = None
    cycle = 0

    def capture():
        nonlocal pending_i
        uio_v = int(dut.uio_out.value)
        if (uio_v >> 6) & 1:
            val = _to_s8(int(dut.uo_out.value))
            if ((uio_v >> 7) & 1) == 0:
                pending_i = val
                i_cycles.append(cycle)
            else:
                assert pending_i is not None
                outputs.append((pending_i, val))
                pending_i = None

    async def step():
        nonlocal cycle
        await ClockCycles(dut.clk, 1)
        cycle += 1
        capture()

    for xi, xq in samples:
        dut.ui_in.value = xi & 0xFF
        dut.uio_in.value = _pack_uio(in_valid=1, in_is_q=0, bypass=bypass_pin, cs_n=1)
        await step()

        dut.ui_in.value = xq & 0xFF
        dut.uio_in.value = _pack_uio(in_valid=1, in_is_q=1, bypass=bypass_pin, cs_n=1)
        await step()

        for _ in range(gap_cycles):
            dut.ui_in.value = 0
            dut.uio_in.value = _pack_uio(in_valid=0, in_is_q=0, bypass=bypass_pin, cs_n=1)
            await step()

    for _ in range(drain):
        dut.uio_in.value = _pack_uio(cs_n=1, bypass=bypass_pin)
        await step()
    return outputs, i_cycles


@cocotb.test()
async def test_mp_core_full(dut):
    """Bit-exact verification of the memory-polynomial core."""
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())
    await reset_dut(dut)

    golden = MpDpdGolden(
        m_taps=M_TAPS,
        arch_id=ARCH_ID,
        use_k5=os.environ.get("USE_K5", "0") == "1",
        frac_bits=int(os.environ.get("FRAC_BITS", "0")),
    )

    # 1. Verify STATUS_ID
    expected_id = (ARCH_ID << 4) | 1
    assert await spi_transfer(dut, 0, 0x01) == expected_id

    # 2. Program all 3*M_TAPS complex coefficients and verify readback
    rng = random.Random(20261124 + M_TAPS)
    for base in (0x08, 0x10, 0x18):
        for off in range(2 * M_TAPS):
            val = rng.randint(-48, 47) & 0xFF
            await spi_transfer(dut, 1, base + off, val)
            golden.write_reg(base + off, val)
            assert await spi_transfer(dut, 0, base + off) == val

    # 3. Enable standalone mode (CTRL = 0x01)
    await spi_transfer(dut, 1, 0x00, 0x01)
    golden.write_reg(0x00, 0x01)

    corners = [(0, 0), (127, 0), (-128, 0), (0, 127), (0, -128), (127, 127), (-128, -128)]
    samples = corners + [(rng.randint(-128, 127), rng.randint(-128, 127)) for _ in range(120)]
    outs, _ = await stream_samples(dut, samples, bypass_pin=0)
    expected = [golden.step(xi, xq, bypass_pin=False) for xi, xq in samples]
    assert outs == expected, f"Standalone mismatch for M_TAPS={M_TAPS}"

    # 4. Flush memory + switch to residual mode with out_shift=2 (CTRL = 0x27)
    await spi_transfer(dut, 1, 0x00, 0x27)
    golden.write_reg(0x00, 0x27)
    outs_res, _ = await stream_samples(dut, samples[:50], bypass_pin=0)
    expected_res = [golden.step(xi, xq, bypass_pin=False) for xi, xq in samples[:50]]
    assert outs_res == expected_res, f"Residual+flush mismatch for M_TAPS={M_TAPS}"

    # 5. Hardware bypass override
    outs_byp, _ = await stream_samples(dut, corners, bypass_pin=1)
    assert outs_byp == corners, "Hardware bypass failed"

    dut._log.info("MicroDPD (M_TAPS=%d) cocotb checks PASSED (bit-exact across %d samples)!", M_TAPS, len(samples) + 50)


@cocotb.test()
async def test_mp_back_to_back_ii8(dut):
    """Back-to-back samples every 8 clocks stay bit-exact (complex rate is fclk/8)."""
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())
    await reset_dut(dut)

    golden = MpDpdGolden(
        m_taps=M_TAPS,
        arch_id=ARCH_ID,
        use_k5=os.environ.get("USE_K5", "0") == "1",
        frac_bits=int(os.environ.get("FRAC_BITS", "0")),
    )
    rng = random.Random(7)
    for base in (0x08, 0x10, 0x18):
        for off in range(2 * M_TAPS):
            val = rng.randint(-40, 40) & 0xFF
            await spi_transfer(dut, 1, base + off, val)
            golden.write_reg(base + off, val)
    await spi_transfer(dut, 1, 0x00, 0x01)
    golden.write_reg(0x00, 0x01)

    samples = [(rng.randint(-128, 127), rng.randint(-128, 127)) for _ in range(32)]
    # I, Q, then exactly six idles: Q-to-Q spacing 8. Seven to nine idles are illegal.
    outs, i_cycles = await stream_samples(dut, samples, bypass_pin=0, gap_cycles=6, drain=32)
    expected = [golden.step(xi, xq, bypass_pin=False) for xi, xq in samples]
    assert outs == expected, f"II=8 mismatch, got {len(outs)} samples"
    assert len(i_cycles) == len(samples)
    gaps = [b - a for a, b in zip(i_cycles, i_cycles[1:])]
    assert gaps, "no back-to-back outputs"
    assert all(g == 8 for g in gaps), f"I-output spacing is not II=8: {gaps[:8]}"


def _golden() -> MpDpdGolden:
    return MpDpdGolden(
        m_taps=M_TAPS,
        arch_id=ARCH_ID,
        use_k5=os.environ.get("USE_K5", "0") == "1",
        frac_bits=int(os.environ.get("FRAC_BITS", "2")),
    )


@cocotb.test()
async def test_reset_defaults_and_c3_64(dut):
    """Reset is coeffs 0, shift 0, DPD off. c3=64 maps (64,0) to (80,0); c3=0 returns (64,0)."""
    clock = Clock(dut.clk, 30, unit="ns")
    cocotb.start_soon(clock.start())
    await reset_dut(dut)

    golden = _golden()
    ctrl = await spi_transfer(dut, 0, 0x00)
    assert ctrl == 0, f"reset CTRL is 0x{ctrl:02x}, expected 0 (dpd off, residual off, shift 0)"
    for addr in (0x08, 0x10, 0x18):
        rb = await spi_transfer(dut, 0, addr)
        assert rb == 0, f"reset coeff 0x{addr:02x} is 0x{rb:02x}"

    # DPD on, standalone, shift 0, only c3_i[0] = 64.
    await spi_transfer(dut, 1, 0x10, 64)
    golden.write_reg(0x10, 64)
    await spi_transfer(dut, 1, 0x00, 0x01)
    golden.write_reg(0x00, 0x01)
    assert await spi_transfer(dut, 0, 0x10) == 64
    outs, _ = await stream_samples(dut, [(64, 0)], gap_cycles=6, drain=40)
    expect = [golden.step(64, 0)]
    assert outs == expect, f"c3=64 RTL {outs} golden {expect}"
    assert outs == [(80, 0)], outs

    # Clear c3. The same sample must come back unchanged, still matching the golden.
    await spi_transfer(dut, 1, 0x00, 0x05)  # flush memory, DPD stays on
    golden.write_reg(0x00, 0x05)
    await spi_transfer(dut, 1, 0x10, 0)
    golden.write_reg(0x10, 0)
    assert await spi_transfer(dut, 0, 0x10) == 0
    outs0, _ = await stream_samples(dut, [(64, 0)], gap_cycles=6, drain=40)
    expect0 = [golden.step(64, 0)]
    assert outs0 == expect0, f"c3=0 RTL {outs0} golden {expect0}"
    assert outs0 == [(64, 0)], outs0


@cocotb.test()
async def test_mp_residual_ii8_shift0_and_shift3(dut):
    """Residual mode at Q-to-Q spacing 8, output shift 0 and shift 3.

    Legal spacing is exactly 8, or 12 or more. Spacing 7, 9, 10, and 11 is
    accepted by the RTL and the shared issue OR then mixes two operands.
    Spacing of 6 or less drops samples in a steady stream. There is no
    backpressure flag. This test does not expect those spacings to pass.
    """
    clock = Clock(dut.clk, 30, unit="ns")
    cocotb.start_soon(clock.start())
    await reset_dut(dut)

    golden = _golden()
    # Nonzero I and Q coefficients so neither lane is a silent (64, 0) case.
    for addr, val in ((0x08, 8), (0x09, -12), (0x10, 64), (0x11, 24), (0x12, 16)):
        await spi_transfer(dut, 1, addr, val & 0xFF)
        golden.write_reg(addr, val)

    samples = [
        (64, 0),
        (64, 32),
        (20, -40),
        (-50, 25),
        (15, 15),
        (-8, 90),
        (100, -20),
        (7, -3),
    ]
    assert any(xq != 0 for _, xq in samples)
    assert any((xi, xq) != (64, 0) for xi, xq in samples)

    async def run_spacing8(ctrl: int, label: str):
        await spi_transfer(dut, 1, 0x00, ctrl)
        golden.write_reg(0x00, ctrl)
        outs, i_cycles = await stream_samples(dut, samples, gap_cycles=6, drain=40)
        expected = [golden.step(xi, xq) for xi, xq in samples]
        assert outs == expected, f"{label} RTL {outs} golden {expected}"
        assert any(ei != 0 for ei, _ in expected), label
        assert any(eq != 0 for _, eq in expected), label
        gaps = [b - a for a, b in zip(i_cycles, i_cycles[1:])]
        assert gaps and all(g == 8 for g in gaps), f"{label} I spacing {gaps}"

    # CTRL 0x03: dpd_en, residual, shift 0. gap_cycles=6 is Q-to-Q spacing 8.
    await run_spacing8(0x03, "residual shift 0")
    # 0x37 flushes the delay line and selects residual shift 3.
    await run_spacing8(0x37, "residual shift 3")


@cocotb.test()
async def test_two_programs_back_to_back_spi(dut):
    """Two full SPI coefficient programs with back-to-back 16-bit writes, each
    followed by a long legal sample stream, staying bit-exact vs the golden.

    This covers what the bounded formal proof (one 16-bit write, cycle <= 40)
    does not: multiple back-to-back SPI writes and reads, a coefficient
    reprogram mid-run, and sample traffic that runs for thousands of clocks.
    """
    clock = Clock(dut.clk, 30, unit="ns")
    cocotb.start_soon(clock.start())
    await reset_dut(dut)

    golden = _golden()
    rng = random.Random(0xB2B)

    async def program(regs):
        for addr, val in regs:
            await spi_transfer(dut, 1, addr, val & 0xFF)
            golden.write_reg(addr, val & 0xFF)

    # Program A: order-1 and order-3 taps written back-to-back, then CTRL.
    prog_a = [
        (0x08, 10), (0x09, -6), (0x0A, 4), (0x0B, -2), (0x0C, 1), (0x0D, 3),
        (0x10, 64), (0x11, 20), (0x12, -16), (0x13, 8), (0x14, -4), (0x15, 12),
    ]
    await program(prog_a)
    await spi_transfer(dut, 1, 0x00, 0x01)  # standalone, DPD on, shift 0
    golden.write_reg(0x00, 0x01)
    # Read back two taps to confirm the back-to-back writes landed.
    assert await spi_transfer(dut, 0, 0x10) == 64
    assert await spi_transfer(dut, 0, 0x09) == ((-6) & 0xFF)

    samples_a = [(rng.randint(-128, 127), rng.randint(-128, 127)) for _ in range(24)]
    outs_a, icyc_a = await stream_samples(dut, samples_a, gap_cycles=6, drain=40)  # spacing 8
    exp_a = [golden.step(xi, xq) for xi, xq in samples_a]
    assert outs_a == exp_a, f"program A mismatch: {outs_a} vs {exp_a}"
    gaps_a = [b - a for a, b in zip(icyc_a, icyc_a[1:])]
    assert gaps_a and all(g == 8 for g in gaps_a), f"program A I spacing {gaps_a}"

    # Program B: different taps written back-to-back, flush + residual shift 2.
    prog_b = [
        (0x08, -20), (0x09, 14), (0x0A, -8), (0x0B, 6), (0x0C, -3), (0x0D, -5),
        (0x10, 48), (0x11, -24), (0x12, 18), (0x13, -10), (0x14, 7), (0x15, -9),
    ]
    await program(prog_b)
    await spi_transfer(dut, 1, 0x00, 0x27)  # flush, residual, DPD on, shift 2
    golden.write_reg(0x00, 0x27)
    assert await spi_transfer(dut, 0, 0x08) == ((-20) & 0xFF)

    samples_b = [(rng.randint(-128, 127), rng.randint(-128, 127)) for _ in range(24)]
    outs_b, icyc_b = await stream_samples(dut, samples_b, gap_cycles=14, drain=48)  # spacing 16
    exp_b = [golden.step(xi, xq) for xi, xq in samples_b]
    assert outs_b == exp_b, f"program B mismatch: {outs_b} vs {exp_b}"
    gaps_b = [b - a for a, b in zip(icyc_b, icyc_b[1:])]
    assert gaps_b and all(g == 16 for g in gaps_b), f"program B I spacing {gaps_b}"

    dut._log.info(
        "two-program back-to-back SPI test PASSED (A=%d, B=%d samples, bit-exact)",
        len(samples_a), len(samples_b),
    )
