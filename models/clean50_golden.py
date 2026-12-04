"""Independent integer golden for the 4x2 dpd_s12 backup.

The gain adder is a 12-bit step, so the coefficient is carried at 4x:

  r2 = sat_u8((I*I + Q*Q + 64) >> 7)
  g  = sat12((c1 << 2) + ((c3 * r2 + 16) >> 5))
  acc += x * g                       # complex, g is the 4x gain
  standalone: sat8(x + ((acc + 128) >> 8))
  residual:   sat8((acc + rnd) >> (8 - out_shift))

All-zero coefficients pass the sample through in standalone mode.
c5 addresses are stored and do not enter the sum.
"""

from __future__ import annotations

from dataclasses import dataclass, field


def to_s8(v: int) -> int:
    v &= 0xFF
    return v - 256 if v >= 128 else v


def sat8(v: int) -> int:
    if v > 127:
        return 127
    if v < -128:
        return -128
    return int(v)


def sat9(v: int) -> int:
    if v > 255:
        return 255
    if v < -256:
        return -256
    return int(v)


def sat12(v: int) -> int:
    if v > 2047:
        return 2047
    if v < -2048:
        return -2048
    return int(v)


@dataclass
class Clean50Golden:
    arch_id: int = 2
    version: int = 1
    m_taps: int = 3
    dpd_en: bool = False
    residual_mode: bool = False
    out_shift: int = 0
    c1_i: list[int] = field(default_factory=list)
    c1_q: list[int] = field(default_factory=list)
    c3_i: list[int] = field(default_factory=list)
    c3_q: list[int] = field(default_factory=list)
    c5_i: list[int] = field(default_factory=list)
    c5_q: list[int] = field(default_factory=list)
    x_i: list[int] = field(default_factory=list)
    x_q: list[int] = field(default_factory=list)
    r2: list[int] = field(default_factory=list)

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
                self.c1_q[t] = to_s8(val)
            else:
                self.c1_i[t] = to_s8(val)
        elif 0x10 <= addr < 0x10 + 2 * self.m_taps:
            t, isq = (addr - 0x10) >> 1, addr & 1
            if isq:
                self.c3_q[t] = to_s8(val)
            else:
                self.c3_i[t] = to_s8(val)
        elif 0x18 <= addr < 0x18 + 2 * self.m_taps:
            t, isq = (addr - 0x18) >> 1, addr & 1
            if isq:
                self.c5_q[t] = to_s8(val)
            else:
                self.c5_i[t] = to_s8(val)

    def read_reg(self, addr: int) -> int:
        if addr == 0x00:
            return (
                ((self.out_shift & 3) << 4)
                | ((1 if self.residual_mode else 0) << 1)
                | (1 if self.dpd_en else 0)
            )
        if addr == 0x01:
            return ((self.arch_id & 0xF) << 4) | (self.version & 0xF)
        if 0x08 <= addr < 0x08 + 2 * self.m_taps:
            t, isq = (addr - 0x08) >> 1, addr & 1
            return (self.c1_q[t] if isq else self.c1_i[t]) & 0xFF
        if 0x10 <= addr < 0x10 + 2 * self.m_taps:
            t, isq = (addr - 0x10) >> 1, addr & 1
            return (self.c3_q[t] if isq else self.c3_i[t]) & 0xFF
        if 0x18 <= addr < 0x18 + 2 * self.m_taps:
            t, isq = (addr - 0x18) >> 1, addr & 1
            return (self.c5_q[t] if isq else self.c5_i[t]) & 0xFF
        return 0

    def step(self, xi: int, xq: int, bypass_pin: bool = False) -> tuple[int, int]:
        xi = to_s8(xi)
        xq = to_s8(xq)
        r2_raw = (xi * xi + xq * xq + 64) >> 7
        r2_new = 255 if r2_raw > 255 else int(r2_raw)
        self.x_i = [xi] + self.x_i[:-1]
        self.x_q = [xq] + self.x_q[:-1]
        self.r2 = [r2_new] + self.r2[:-1]
        if bypass_pin or not self.dpd_en:
            return xi, xq
        acc_i = 0
        acc_q = 0
        for m in range(self.m_taps):
            rm = self.r2[m]
            gi = sat12((self.c1_i[m] << 2) + ((self.c3_i[m] * rm + 16) >> 5))
            gq = sat12((self.c1_q[m] << 2) + ((self.c3_q[m] * rm + 16) >> 5))
            acc_i += self.x_i[m] * gi - self.x_q[m] * gq
            acc_q += self.x_i[m] * gq + self.x_q[m] * gi
        shift = 8 - self.out_shift if self.residual_mode else 8
        rnd = 1 << (shift - 1)
        di = (acc_i + rnd) >> shift
        dq = (acc_q + rnd) >> shift
        if self.residual_mode:
            return sat8(di), sat8(dq)
        return sat8(xi + di), sat8(xq + dq)
