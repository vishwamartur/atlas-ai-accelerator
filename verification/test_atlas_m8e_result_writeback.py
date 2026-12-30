import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")


@cocotb.test()
async def writes_all_sixteen_words_in_order(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.start.value = 0
    dut.base_addr.value = 40
    dut.result_matrix.value = 0
    dut.mem_ready.value = 0
    dut.mem_rsp_valid.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(3):
        await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

    rng = random.Random(0xA71E)
    words = [rng.getrandbits(32) for _ in range(16)]
    packed = sum(word << (32 * i) for i, word in enumerate(words))
    dut.result_matrix.value = packed
    dut.start.value = 1
    await tick(dut)
    dut.start.value = 0

    observed = []
    for _ in range(80):
        await Timer(1, units="ns")
        if int(dut.mem_req.value):
            assert int(dut.mem_write.value) == 1
            assert int(dut.mem_byte_en.value) == 0xF
            observed.append((int(dut.mem_addr.value), int(dut.mem_wdata.value)))
            dut.mem_ready.value = 1
            await tick(dut)
            dut.mem_ready.value = 0
            dut.mem_rsp_valid.value = 1
            await tick(dut)
            dut.mem_rsp_valid.value = 0
        else:
            await tick(dut)
        if int(dut.done.value):
            break

    assert observed == [(40 + i, words[i]) for i in range(16)]
    assert int(dut.done.value) == 1
    assert int(dut.busy.value) == 0
