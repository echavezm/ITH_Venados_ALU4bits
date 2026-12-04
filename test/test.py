# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Iniciando verificacion de la ALU de 4/8 bits")

    # Reloj de 10 us (100 KHz) - usa unit="us" para cocotb 2.x
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    # Reset inicial
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 1)

    # Verificar que uio_oe habilite las salidas de estado [7:3] y deje entradas [2:0]
    assert int(dut.uio_oe.value) == 0b11111000

    # 1. SUMA sin acarreo (M=0, S=00 -> uio_in=000): A=5, B=3 -> Y=8, Cout=0
    dut.ui_in.value = (3 << 4) | 5
    dut.uio_in.value = 0b000
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 8
    assert (int(dut.uio_out.value) >> 3) & 1 == 0  # Cout = 0

    # 1b. SUMA con acarreo (M=0, S=00 -> uio_in=000): A=15, B=3 -> Y=18 (0x12), Cout=1
    dut.ui_in.value = (3 << 4) | 15
    dut.uio_in.value = 0b000
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 18
    assert (int(dut.uio_out.value) >> 3) & 1 == 1  # Cout = 1

    # 2. RESTA sin prestamo (M=0, S=01 -> uio_in=001): A=9, B=4 -> Y=5, Bout=0
    dut.ui_in.value = (4 << 4) | 9
    dut.uio_in.value = 0b001
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 5
    assert (int(dut.uio_out.value) >> 4) & 1 == 0  # Bout = 0

    # 2b. RESTA con prestamo (M=0, S=01 -> uio_in=001): A=3, B=5 -> Bout=1
    dut.ui_in.value = (5 << 4) | 3
    dut.uio_in.value = 0b001
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uio_out.value) >> 4) & 1 == 1  # Bout = 1

    # 3. MULTIPLICACION 4x4 bits (M=0, S=10 -> uio_in=010): A=6, B=7 -> Y=42
    dut.ui_in.value = (7 << 4) | 6
    dut.uio_in.value = 0b010
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 42

    # 4. DIVISION 2 bits (M=0, S=11 -> uio_in=011): A[1:0]=3, B[1:0]=2 -> Q=1, R=1 -> Y=0x11 (17)
    dut.ui_in.value = (2 << 4) | 3
    dut.uio_in.value = 0b011
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0x11
    assert (int(dut.uio_out.value) >> 5) & 1 == 0  # ERR_DIV = 0

    # 4b. DIVISION por cero (M=0, S=11 -> uio_in=011): A[1:0]=3, B[1:0]=0 -> ERR_DIV=1
    dut.ui_in.value = (0 << 4) | 3
    dut.uio_in.value = 0b011
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uio_out.value) >> 5) & 1 == 1  # ERR_DIV = 1

    # 5. AND logico (M=1, S=00 -> uio_in=100): 0b1100 & 0b1010 = 0b1000 (8)
    dut.ui_in.value = (0b1010 << 4) | 0b1100
    dut.uio_in.value = 0b100
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0b1000

    # 6. OR logico (M=1, S=01 -> uio_in=101): 0b1100 | 0b1010 = 0b1110 (14)
    dut.uio_in.value = 0b101
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0b1110

    # 7. NAND logico (M=1, S=10 -> uio_in=110): ~(0b1100 & 0b1010) & 0xF = 0b0111 (7)
    dut.uio_in.value = 0b110
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0b0111

    # 8. NOR logico (M=1, S=11 -> uio_in=111): ~(0b1100 | 0b1010) & 0xF = 0b0001 (1)
    dut.uio_in.value = 0b111
    await ClockCycles(dut.clk, 1)
    assert int(dut.uo_out.value) == 0b0001

    dut._log.info("Todas las pruebas de la ALU pasaron correctamente")
