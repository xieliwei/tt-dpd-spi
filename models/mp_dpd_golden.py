"""Independent bit-accurate Python golden model for MicroDPD Candidates B & C (`dpd_mp_core.v`)."""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import List, Tuple


def _to_s8(v: int) -> int:
    v &= 0xFF
    return v - 256 if v >= 128 else v


def _sat8(v: int) -> int:
    return 127 if v > 127 else (-128 if v < -128 else int(v))


def _sat9(v: int) -> int:
    return 255 if v > 255 else (-256 if v < -256 else int(v))


def _sat12(v: int) -> int:
    return 2047 if v > 2047 else (-2048 if v < -2048 else int(v))


@dataclass
class MpDpdGolden:
    """Bit-accurate golden model for `dpd_mp_core` (M_TAPS=3 -> Cand B, M_TAPS=4 -> Cand C)."""

    m_taps: int = 3
    arch_id: int = 2
    use_k5: bool = True
    # Extra fraction bits under Q2.6 in the Horner gain. 0 is the original >>7 path.
    frac_bits: int = 0
    dpd_en: bool = False
    residual_mode: bool = False
    out_shift: int = 0
    c1_i: List[int] = field(default_factory=list)
    c1_q: List[int] = field(default_factory=list)
    c3_i: List[int] = field(default_factory=list)
    c3_q: List[int] = field(default_factory=list)
    c5_i: List[int] = field(default_factory=list)
    c5_q: List[int] = field(default_factory=list)
    x_i: List[int] = field(default_factory=list)
    x_q: List[int] = field(default_factory=list)
    r2: List[int] = field(default_factory=list)

    def __post_init__(self) -> None:
        self.reset()

    def reset(self) -> None:
        self.dpd_en = False
        self.residual_mode = False
        self.out_shift = 0
        self.c1_i = [0] * self.m_taps
        self.c1_q = [0] * self.m_taps
        self.c3_i = [0] * self.m_taps
        self.c3_q = [0] * self.m_taps
        self.c5_i = [0] * self.m_taps
        self.c5_q = [0] * self.m_taps
        self.flush_mem()

    def flush_mem(self) -> None:
        self.x_i = [0] * self.m_taps
        self.x_q = [0] * self.m_taps
        self.r2 = [0] * self.m_taps

    def write_reg(self, addr: int, val: int) -> None:
        val &= 0xFF
        if addr == 0x00:
            self.dpd_en = bool(val & 0x01)
            self.residual_mode = bool(val & 0x02)
            if val & 0x04:
                self.flush_mem()
            self.out_shift = (val >> 4) & 0x03
        elif 0x08 <= addr < 0x08 + 2 * self.m_taps:
            t, isq = (addr - 0x08) >> 1, addr & 1
            if isq:
                self.c1_q[t] = _to_s8(val)
            else:
                self.c1_i[t] = _to_s8(val)
        elif 0x10 <= addr < 0x10 + 2 * self.m_taps:
            t, isq = (addr - 0x10) >> 1, addr & 1
            if isq:
                self.c3_q[t] = _to_s8(val)
            else:
                self.c3_i[t] = _to_s8(val)
        elif 0x18 <= addr < 0x18 + 2 * self.m_taps:
            t, isq = (addr - 0x18) >> 1, addr & 1
            if isq:
                self.c5_q[t] = _to_s8(val)
            else:
                self.c5_i[t] = _to_s8(val)

    def read_reg(self, addr: int) -> int:
        if addr == 0x00:
            return ((self.out_shift & 3) << 4) | ((1 if self.residual_mode else 0) << 1) | (1 if self.dpd_en else 0)
        if addr == 0x01:
            return ((self.arch_id & 0xF) << 4) | 0x1
        if 0x08 <= addr < 0x08 + 2 * self.m_taps:
            t, isq = (addr - 0x08) >> 1, addr & 1
            return (self.c1_q[t] if isq else self.c1_i[t]) & 0xFF
        if 0x10 <= addr < 0x10 + 2 * self.m_taps:
            t, isq = (addr - 0x10) >> 1, addr & 1
            return (self.c3_q[t] if isq else self.c3_i[t]) & 0xFF
        if 0x18 <= addr < 0x18 + 2 * self.m_taps:
            t, isq = (addr - 0x18) >> 1, addr & 1
            return (self.c5_q[t] if isq else self.c5_i[t]) & 0xFF
        return 0x00

    def step(self, xi: int, xq: int, bypass_pin: bool = False) -> Tuple[int, int]:
        xi = _to_s8(xi)
        xq = _to_s8(xq)
        r2_raw = (xi * xi + xq * xq + 64) >> 7
        r2_new = 255 if r2_raw > 255 else r2_raw

        self.x_i = [xi] + self.x_i[:-1]
        self.x_q = [xq] + self.x_q[:-1]
        self.r2 = [r2_new] + self.r2[:-1]

        if bypass_pin or not self.dpd_en:
            return xi, xq

        acc_i = 0
        acc_q = 0
        extra = self.frac_bits
        for m in range(self.m_taps):
            rm = self.r2[m]
            if extra:
                shift = 7 - extra
                rnd_h = 1 << (shift - 1)

                def _keep(cq: int) -> int:
                    return (cq * rm + rnd_h) >> shift

                if self.use_k5:
                    s3_i = _sat12((self.c3_i[m] << extra) + _keep(self.c5_i[m]))
                    s3_q = _sat12((self.c3_q[m] << extra) + _keep(self.c5_q[m]))
                    p3_i = (s3_i * rm + 64) >> 7
                    p3_q = (s3_q * rm + 64) >> 7
                else:
                    p3_i = _keep(self.c3_i[m])
                    p3_q = _keep(self.c3_q[m])
                gi = _sat12((self.c1_i[m] << extra) + p3_i)
                gq = _sat12((self.c1_q[m] << extra) + p3_q)
            else:
                if self.use_k5:
                    p5_i = (self.c5_i[m] * rm + 64) >> 7
                    p5_q = (self.c5_q[m] * rm + 64) >> 7
                    s3_i = _sat9(self.c3_i[m] + p5_i)
                    s3_q = _sat9(self.c3_q[m] + p5_q)
                else:
                    s3_i = self.c3_i[m]
                    s3_q = self.c3_q[m]
                p3_i = (s3_i * rm + 64) >> 7
                p3_q = (s3_q * rm + 64) >> 7
                gi = _sat9(self.c1_i[m] + p3_i)
                gq = _sat9(self.c1_q[m] + p3_q)

            acc_i += self.x_i[m] * gi - self.x_q[m] * gq
            acc_q += self.x_i[m] * gq + self.x_q[m] * gi

        if self.residual_mode:
            sh = 6 - self.out_shift + extra
            rnd = 1 << (sh - 1)
            return _sat8((acc_i + rnd) >> sh), _sat8((acc_q + rnd) >> sh)
        bias = 1 << (5 + extra)
        di = (acc_i + bias) >> (6 + extra)
        dq = (acc_q + bias) >> (6 + extra)
        return _sat8(xi + di), _sat8(xq + dq)
