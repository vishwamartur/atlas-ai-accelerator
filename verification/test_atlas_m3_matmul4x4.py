import random
import cocotb
from cocotb.triggers import Timer
from reference.atlas_reference import matmul4x4_int8

async def tick(dut):
    dut.clk.value = 0
    await Timer(5, units="ns")
    dut.clk.value = 1
    await Timer(5, units="ns")

def pack_matrix(matrix):
    value = 0
    for row in range(4):
        for col in range(4):
            value |= (matrix[row][col] & 0xFF) << (8 * (row * 4 + col))
    return value

def unpack_matrix(signal):
    raw = int(signal.value)
    vals = []
    for i in range(16):
        value = (raw >> (32 * i)) & 0xFFFFFFFF
        vals.append(value - (1 << 32) if value & 0x80000000 else value)
    return [vals[i:i+4] for i in range(0, 16, 4)]

async def reset(dut):
    dut.rst_n.value = 0
    dut.start.value = 0
    dut.a_matrix.value = 0
    dut.b_matrix.value = 0
    await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

async def execute(dut, a, b):
    dut.a_matrix.value = pack_matrix(a)
    dut.b_matrix.value = pack_matrix(b)
    dut.start.value = 1
    await tick(dut)
    dut.start.value = 0
    assert int(dut.busy.value) == 1
    seen = 0
    for _ in range(16):
        await tick(dut)
        seen |= int(dut.c_valid.value)
        if int(dut.done.value):
            break
    assert int(dut.done.value) == 1
    assert int(dut.busy.value) == 0
    assert seen == 0xFFFF
    assert unpack_matrix(dut.c_matrix) == matmul4x4_int8(a, b)

@cocotb.test()
async def ordinary_matrix_interface_directed(dut):
    await reset(dut)
    a = [[1, -2, 3, 4], [-128, 127, -1, 0], [7, 8, 9, 10], [-5, -6, -7, -8]]
    b = [[2, 3, -4, 5], [-1, 2, 3, -4], [127, -128, 1, 0], [8, 7, 6, 5]]
    await execute(dut, a, b)

@cocotb.test()
async def randomized_multiplications(dut):
    await reset(dut)
    rng = random.Random(0xA71A53)
    for _ in range(30):
        a = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        b = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        await execute(dut, a, b)
