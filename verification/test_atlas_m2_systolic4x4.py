import random
import cocotb
from cocotb.triggers import Timer
from reference.atlas_reference import matmul4x4_int8

async def tick(dut):
    dut.clk.value = 0
    await Timer(5, units="ns")
    dut.clk.value = 1
    await Timer(5, units="ns")

def pack_i8(values):
    packed = 0
    for i, value in enumerate(values):
        packed |= (value & 0xFF) << (8 * i)
    return packed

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
    dut.a_valid.value = 0
    dut.b_valid.value = 0
    dut.a_west.value = 0
    dut.b_north.value = 0
    await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

async def run_matrix(dut, a, b):
    dut.start.value = 1
    dut.a_valid.value = 0
    dut.b_valid.value = 0
    await tick(dut)
    dut.start.value = 0
    # Canonical wavefront: A[i][k] at k+i; B[k][j] at k+j.
    for cycle in range(10):
        av = [0, 0, 0, 0]
        bv = [0, 0, 0, 0]
        a_values = [0, 0, 0, 0]
        b_values = [0, 0, 0, 0]
        for row in range(4):
            k = cycle - row
            if 0 <= k < 4:
                av[row] = 1
                a_values[row] = a[row][k]
        for col in range(4):
            k = cycle - col
            if 0 <= k < 4:
                bv[col] = 1
                b_values[col] = b[k][col]
        dut.a_valid.value = sum(bit << i for i, bit in enumerate(av))
        dut.b_valid.value = sum(bit << i for i, bit in enumerate(bv))
        dut.a_west.value = pack_i8(a_values)
        dut.b_north.value = pack_i8(b_values)
        await tick(dut)
        expected_mask = 0
        for row in range(4):
            for col in range(4):
                if cycle == 3 + row + col:
                    expected_mask |= 1 << (row * 4 + col)
        assert int(dut.c_valid.value) == expected_mask, (cycle, hex(int(dut.c_valid.value)), hex(expected_mask))
    assert unpack_matrix(dut.c_matrix) == matmul4x4_int8(a, b)

@cocotb.test()
async def canonical_wavefront_directed(dut):
    await reset(dut)
    a = [[1, -2, 3, 4], [-128, 127, -1, 0], [7, 8, 9, 10], [-5, -6, -7, -8]]
    b = [[2, 3, -4, 5], [-1, 2, 3, -4], [127, -128, 1, 0], [8, 7, 6, 5]]
    await run_matrix(dut, a, b)

@cocotb.test()
async def deterministic_random_wavefronts(dut):
    await reset(dut)
    rng = random.Random(0xA71A52)
    for _ in range(30):
        a = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        b = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        await run_matrix(dut, a, b)
