import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer
from atlas_m7_reference import bits_bf16, bits_f32, reference, is_supported_bf16, is_supported_fp32


@cocotb.test()
async def bf16_mac_directed_and_random(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.valid_in.value = 0
    dut.a_bf16.value = 0
    dut.b_bf16.value = 0
    dut.acc_fp32.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)

    rng = random.Random(0xA71A5)
    vectors = [
        (bits_bf16(1.5), bits_bf16(2.0), bits_f32(0.25)),
        (bits_bf16(-3.0), bits_bf16(0.5), bits_f32(1.0)),
        (bits_bf16(0.0), bits_bf16(4.0), bits_f32(-2.0)),
        (bits_bf16(1.0), bits_bf16(1.0), bits_f32(-1.0)),
    ]
    for _ in range(250):
        # Keep exponents in a moderate range to exercise alignment,
        # cancellation and rounding without overflowing the reference.
        av = rng.uniform(-16.0, 16.0)
        bv = rng.uniform(-16.0, 16.0)
        cv = rng.uniform(-100.0, 100.0)
        vectors.append((bits_bf16(av), bits_bf16(bv), bits_f32(cv)))

    for a, b, acc in vectors:
        assert is_supported_bf16(a) and is_supported_bf16(b)
        assert is_supported_fp32(acc)
        dut.a_bf16.value = a
        dut.b_bf16.value = b
        dut.acc_fp32.value = acc
        dut.valid_in.value = 1
        await RisingEdge(dut.clk)
        await Timer(1, units="ns")
        assert int(dut.valid_out.value) == 1
        expected = reference(a, b, acc)
        actual = int(dut.result_fp32.value)
        assert actual == expected, (
            f"a={a:04x} b={b:04x} acc={acc:08x} "
            f"expected={expected:08x} actual={actual:08x}"
        )
    dut.valid_in.value = 0
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")
    assert int(dut.valid_out.value) == 0
