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

def unpack_i32_matrix(signal):
    raw = int(signal.value)
    values = []
    for i in range(16):
        value = (raw >> (32 * i)) & 0xFFFFFFFF
        if value & 0x80000000:
            value -= 1 << 32
        values.append(value)
    return [values[i:i+4] for i in range(0, 16, 4)]

async def reset(dut):
    dut.rst_n.value = 0
    dut.start.value = 0
    dut.valid_in.value = 0
    dut.a_rows.value = 0
    dut.b_cols.value = 0
    await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

async def run_tile(dut, a_beats, b_beats, gaps=None):
    gaps = gaps or set()
    for k in range(4):
        for _ in range(1 if k not in gaps else 2):
            if k in gaps:
                dut.valid_in.value = 0
                dut.start.value = 0
                await tick(dut)
                gaps.remove(k)
                break
        dut.valid_in.value = 1
        dut.start.value = int(k == 0)
        dut.a_rows.value = pack_i8(a_beats[k])
        dut.b_cols.value = pack_i8(b_beats[k])
        await tick(dut)
        assert int(dut.valid_out.value) == int(k == 3)

@cocotb.test()
async def directed_and_gapped_matrix_tiles(dut):
    await reset(dut)
    a = [
        [1, -2, 3, 4],
        [-128, 127, -1, 0],
        [7, 8, 9, 10],
        [-5, -6, -7, -8],
    ]
    b = [
        [2, 3, -4, 5],
        [-1, 2, 3, -4],
        [127, -128, 1, 0],
        [8, 7, 6, 5],
    ]
    await run_tile(dut, a, b, gaps={1})
    assert unpack_i32_matrix(dut.c_matrix) == matmul4x4_int8(a, b)

@cocotb.test()
async def randomized_repeated_tiles(dut):
    await reset(dut)
    rng = random.Random(0xA71A5)
    for _ in range(100):
        a = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        b = [[rng.randint(-128, 127) for _ in range(4)] for _ in range(4)]
        await run_tile(dut, a, b)
        assert unpack_i32_matrix(dut.c_matrix) == matmul4x4_int8(a, b)
