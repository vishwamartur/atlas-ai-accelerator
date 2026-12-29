import random
import cocotb
from cocotb.triggers import Timer
from reference.atlas_reference import mac

async def tick(dut):
    dut.clk.value = 0
    await Timer(5, units="ns")
    dut.clk.value = 1
    await Timer(5, units="ns")

def as_signed(handle, bits):
    raw = int(handle.value)
    sign = 1 << (bits - 1)
    return raw - (1 << bits) if raw & sign else raw

@cocotb.test()
async def reset_and_directed_vectors(dut):
    dut.rst_n.value = 0
    dut.valid_in.value = 0
    dut.a.value = 0
    dut.b.value = 0
    dut.acc_in.value = 0
    await tick(dut)
    assert int(dut.valid_out.value) == 0
    assert as_signed(dut.result, 32) == 0

    dut.rst_n.value = 1
    vectors = [
        (10, 20, 100),
        (-10, 20, 100),
        (-128, -128, 0),
        (127, 127, -1000),
        (0, -128, 1234),
        (-1, 1, -2147483648),
        (1, 1, 2147483647),
    ]
    for a, b, acc in vectors:
        dut.valid_in.value = 1
        dut.a.value = a & 0xFF
        dut.b.value = b & 0xFF
        dut.acc_in.value = acc & 0xFFFFFFFF
        await tick(dut)
        assert int(dut.valid_out.value) == 1
        assert as_signed(dut.result, 32) == mac(a, b, acc), (a, b, acc)

    dut.valid_in.value = 0
    previous = int(dut.result.value)
    await tick(dut)
    assert int(dut.valid_out.value) == 0
    assert int(dut.result.value) == previous

@cocotb.test()
async def deterministic_randomized_vectors(dut):
    dut.rst_n.value = 0
    dut.valid_in.value = 0
    dut.a.value = 0
    dut.b.value = 0
    dut.acc_in.value = 0
    await tick(dut)
    dut.rst_n.value = 1

    rng = random.Random(0xA71A5)
    for _ in range(1000):
        a = rng.randint(-128, 127)
        b = rng.randint(-128, 127)
        acc = rng.randint(-(1 << 31), (1 << 31) - 1)
        dut.valid_in.value = 1
        dut.a.value = a & 0xFF
        dut.b.value = b & 0xFF
        dut.acc_in.value = acc & 0xFFFFFFFF
        await tick(dut)
        assert int(dut.valid_out.value) == 1
        assert as_signed(dut.result, 32) == mac(a, b, acc)
