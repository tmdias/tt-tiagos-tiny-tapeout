# File        : test.py
# Project     : Tiny Tapeout - Traffic Light Controller
# Author      : Tiago M Dias
# Affiliation : Instituto Superior de Engenharia de Lisboa (ISEL)
# Email       : tiago.dias@isel.pt
# Date        : 2026-11-29
# Revision    : 1.0
# Copyright (c) 2026 Tiago M Dias
# SPDX-License-Identifier: Apache-2.0
# Description : Pin-level functional tests for RTL and gate-level simulation.

import cocotb
from cocotb.triggers import Timer

INIT, GUARD, GREEN, LOAD_Y, YELLOW, SETUP_R, LOAD_R, RED = 0, 3, 1, 7, 5, 4, 6, 2
HEX = (0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07,
       0x7f, 0x6f, 0x77, 0x7c, 0x39, 0x5e, 0x79, 0x71)
LIGHTS = {INIT: 7, GUARD: 4, GREEN: 4, LOAD_Y: 2, YELLOW: 2,
          SETUP_R: 1, LOAD_R: 1, RED: 1}


class Board:
    """Advance the external clock explicitly; preserve all divider ratios."""

    def __init__(self, dut):
        self.dut = dut
        self.inputs = 0
        self.cycles = 0
        self.last = None
        self.rises = []

    async def tick(self, n=1, check=True):
        for _ in range(n):
            self.dut.clk.value = 0
            await Timer(500, unit="ns")
            self.dut.clk.value = 1
            await Timer(500, unit="ns")
            self.cycles += 1
            if check:
                io = int(self.dut.uio_out.value)
                assert int(self.dut.uio_oe.value) == 255
                assert io & 7 == LIGHTS[self.state], (self.state, io)
                if self.state != RED:
                    assert self.segments == 0, (self.state, self.segments)
                osc = (io >> 6) & 1
                if osc and self.last == 0:
                    self.rises.append(self.cycles)
                self.last = osc

    @property
    def state(self):
        return (int(self.dut.uio_out.value) >> 3) & 7

    @property
    def pending(self):
        return (int(self.dut.uo_out.value) >> 7) & 1

    @property
    def segments(self):
        return int(self.dut.uo_out.value) & 127

    @property
    def matched(self):
        return (int(self.dut.uio_out.value) >> 7) & 1

    def config(self, guard, red):
        self.inputs = (self.inputs & 1) | (guard << 1) | (red << 4)
        self.dut.ui_in.value = self.inputs

    def button(self, level):
        self.inputs = (self.inputs & 254) | int(level)
        self.dut.ui_in.value = self.inputs

    async def reset(self, guard, red):
        self.dut.clk.value = 0
        self.dut.ena.value = 1
        self.dut.uio_in.value = 0
        self.dut.rst_n.value = 1
        self.inputs = 0
        self.config(guard, red)
        await Timer(500, unit="ns")
        self.dut.rst_n.value = 0
        await self.tick(5, check=False)
        assert self.state == INIT
        assert int(self.dut.uio_out.value) & 7 == 7
        assert self.pending == 0 and self.segments == 0
        self.dut.rst_n.value = 1
        self.last = 0
        self.rises.clear()
        await self.tick(3)
        assert self.state == GUARD

    async def wait_state(self, target, limit):
        for _ in range(limit + 1):
            if self.state == target:
                return
            await self.tick()
        raise AssertionError(f"state {target} not reached; current={self.state}")

    async def countdown(self, expected, enqueue=False):
        await self.wait_state(RED, 5000)
        assert self.segments == HEX[expected]
        observed = []
        last_digit = None
        for i in range((expected + 2) * 1024):
            if self.state != RED:
                break
            digit = HEX.index(self.segments)
            if digit != last_digit:
                observed.append(digit)
                last_digit = digit
            if enqueue and i == 5:
                self.button(1)
            if enqueue and i == 125:
                assert self.pending == 1
                self.button(0)
            await self.tick()
        else:
            raise AssertionError("red countdown did not terminate")
        assert self.state == GUARD
        assert [x for x in observed if x != 0] == list(range(expected, 0, -1)), observed
        assert observed[-1] in (0, 1)
        assert self.segments == 0


@cocotb.test()
async def default_cycle_and_pending_during_red(dut):
    """FSD parameters, early request, default red time, and deferred request."""
    b = Board(dut)
    await b.reset(6, 0)
    b.button(1)
    await b.tick(100)
    assert b.pending == 1 and b.state == GUARD
    b.button(0)
    await b.tick(100)
    # Configuration changes must not take effect until reset.
    b.config(0, 1)
    await b.wait_state(GREEN, 7000)
    assert b.matched == 1 and len(b.rises) == 6
    await b.wait_state(YELLOW, 4)
    assert b.pending == 0
    start = b.cycles
    await b.wait_state(RED, 5000)
    assert 3 * 1024 <= b.cycles - start <= 4 * 1024 + 8
    await b.countdown(9, enqueue=True)
    assert b.pending == 1
    await b.wait_state(GREEN, 7000)
    assert b.matched == 1
    await b.wait_state(YELLOW, 4)
    assert b.pending == 0
    assert all(y-x == 1024 for x,y in zip(b.rises, b.rises[1:]))


@cocotb.test()
async def zero_guard_short_red_and_held_button(dut):
    """A short pulse is rejected and a held button creates only one request."""
    b = Board(dut)
    await b.reset(0, 1)
    await b.wait_state(GREEN, 4)
    assert b.matched == 1
    b.button(1)
    await b.tick(8)
    b.button(0)
    await b.tick(100)
    assert b.pending == 0 and b.state == GREEN
    b.button(1)
    await b.wait_state(YELLOW, 120)
    assert b.pending == 0
    await b.countdown(1)
    await b.wait_state(GREEN, 4)
    await b.tick(1100)
    assert b.state == GREEN and b.pending == 0
    b.button(0)
    await b.tick(100)
    b.button(1)
    await b.wait_state(YELLOW, 120)
    assert b.pending == 0


@cocotb.test()
async def maximum_configuration_and_reset(dut):
    """Exercise the full hexadecimal range and reset during operation."""
    b = Board(dut)
    await b.reset(7, 15)
    b.button(1)
    await b.tick(100)
    b.button(0)
    await b.wait_state(GREEN, 8000)
    assert b.matched == 1 and len(b.rises) == 7
    await b.wait_state(YELLOW, 4)
    await b.countdown(15)
    await b.wait_state(GREEN, 8000)
    assert b.state == GREEN and b.pending == 0
    b.button(1)
    await b.wait_state(YELLOW, 120)
    await b.reset(0, 2)
    await b.wait_state(GREEN, 4)
    assert b.pending == 0
    b.button(1)
    await b.wait_state(YELLOW, 120)
    await b.countdown(2)
