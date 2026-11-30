# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge

HOST_VALID = 0x01
HOST_READY = 0x02
DEVICE_VALID = 0x04
RESPONSE_READY = 0x08


async def settle(dut):
    await FallingEdge(dut.clk)


async def send_byte(dut, value):
    while not (int(dut.uio_out.value) & HOST_READY):
        await RisingEdge(dut.clk)
        await settle(dut)

    dut.ui_in.value = value
    dut.uio_in.value = (int(dut.uio_in.value) | HOST_VALID) & 0xFF

    await RisingEdge(dut.clk)
    await settle(dut)
    dut.uio_in.value = int(dut.uio_in.value) & ~HOST_VALID & 0xFF


async def send_word(dut, word):
    await send_byte(dut, word & 0xFF)
    await send_byte(dut, (word >> 8) & 0xFF)


async def load_program(dut, words):
    await send_byte(dut, 0x01)
    await send_byte(dut, len(words))

    for word in words:
        await send_word(dut, word)


async def receive_byte(dut, stall_cycles=0):
    while not (int(dut.uio_out.value) & DEVICE_VALID):
        await RisingEdge(dut.clk)
        await settle(dut)

    await settle(dut)
    data = int(dut.uo_out.value)

    for _ in range(stall_cycles):
        await RisingEdge(dut.clk)
        await settle(dut)
        assert int(dut.uio_out.value) & DEVICE_VALID
        assert int(dut.uo_out.value) == data

    dut.uio_in.value = (int(dut.uio_in.value) | RESPONSE_READY) & 0xFF
    await RisingEdge(dut.clk)
    await settle(dut)
    dut.uio_in.value = int(dut.uio_in.value) & ~RESPONSE_READY & 0xFF

    return data


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)
    await settle(dut)

    assert int(dut.uio_oe.value) == 0b00000110

    dut._log.info("Reject execution with no loaded program")
    await send_byte(dut, 0x02)
    await ClockCycles(dut.clk, 3)
    await settle(dut)
    assert not (int(dut.uio_out.value) & DEVICE_VALID)
    assert int(dut.uio_out.value) & HOST_READY

    dut._log.info("Reject invalid program lengths")
    await send_byte(dut, 0x01)
    await send_byte(dut, 0x00)
    await ClockCycles(dut.clk, 2)
    await settle(dut)
    assert not (int(dut.uio_out.value) & DEVICE_VALID)
    assert int(dut.uio_out.value) & HOST_READY

    await send_byte(dut, 0x01)
    await send_byte(dut, 0x09)
    await ClockCycles(dut.clk, 2)
    await settle(dut)
    assert not (int(dut.uio_out.value) & DEVICE_VALID)
    assert int(dut.uio_out.value) & HOST_READY

    dut._log.info("Ignore unknown command")
    await send_byte(dut, 0x55)
    await ClockCycles(dut.clk, 2)
    await settle(dut)
    assert not (int(dut.uio_out.value) & DEVICE_VALID)
    assert int(dut.uio_out.value) & HOST_READY

    dut._log.info("Load demonstration program")
    await load_program(
        dut,
        [
            0x100F,
            0x1419,
            0x2800,
            0x3900,
            0x2E00,
            0x4C00,
            0x0000,
        ],
    )

    dut._log.info("Execute demonstration program")
    await send_byte(dut, 0x02)
    await ClockCycles(dut.clk, 1)
    await settle(dut)
    assert not (int(dut.uio_out.value) & HOST_READY)

    expected = [0x0F, 0x00, 0x19, 0x00, 0x28, 0x00, 0x19, 0x00]
    received = []

    for index in range(8):
        received.append(await receive_byte(dut, index % 3))

    assert received == expected

    await ClockCycles(dut.clk, 2)
    await settle(dut)
    assert not (int(dut.uio_out.value) & DEVICE_VALID)
    assert int(dut.uio_out.value) & HOST_READY

    dut._log.info("Axiom host protocol test passed")
