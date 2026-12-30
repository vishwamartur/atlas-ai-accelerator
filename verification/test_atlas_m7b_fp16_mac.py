import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer
from atlas_m7_reference import bits_f32, is_supported_fp32


def bits_fp16(value):
    # Python struct '<e' implements IEEE binary16 conversion.
    import struct
    return struct.unpack(">H", struct.pack(">e", value))[0]


def fp16_value(bits):
    import struct
    return struct.unpack(">e", struct.pack(">H", bits))[0]


def reference(a, b, acc):
    import struct
    av, bv = fp16_value(a), fp16_value(b)
    cv = struct.unpack(">f", struct.pack(">I", acc))[0]
    out = struct.unpack(">f", struct.pack(">f", av * bv + cv))[0]
    return bits_f32(out)


def supported_fp16(bits):
    exp, frac = (bits >> 10) & 31, bits & 1023
    return exp not in (0, 31) or (exp == 0 and frac == 0)


@cocotb.test()
async def fp16_mac_directed_and_random(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.valid_in.value = 0
    dut.a_fp16.value = 0
    dut.b_fp16.value = 0
    dut.acc_fp32.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)

    rng = random.Random(0xA71B5)
    vectors = [
        (bits_fp16(1.5), bits_fp16(2.0), bits_f32(0.25)),
        (bits_fp16(-3.0), bits_fp16(0.5), bits_f32(1.0)),
        (bits_fp16(0.0), bits_fp16(4.0), bits_f32(-2.0)),
        (bits_fp16(1.0), bits_fp16(1.0), bits_f32(-1.0)),
    ]
    for _ in range(300):
        av = rng.uniform(-16.0, 16.0)
        bv = rng.uniform(-16.0, 16.0)
        cv = rng.uniform(-100.0, 100.0)
        vectors.append((bits_fp16(av), bits_fp16(bv), bits_f32(cv)))

    for a, b, acc in vectors:
        assert supported_fp16(a) and supported_fp16(b)
        assert is_supported_fp32(acc)
        dut.a_fp16.value = a
        dut.b_fp16.value = b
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
