import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


async def host_access(dut, write, addr, data=0, byte_en=0xF):
    dut.host_req.value = 1
    dut.host_write.value = int(write)
    dut.host_addr.value = addr
    dut.host_wdata.value = data
    dut.host_byte_en.value = byte_en
    for _ in range(30):
        await Timer(1, units="ns")
        if int(dut.host_ready.value):
            await RisingEdge(dut.clk)
            await Timer(1, units="ns")
            assert int(dut.host_rsp_valid.value) == 1
            result = int(dut.host_rdata.value)
            dut.host_req.value = 0
            await RisingEdge(dut.clk)
            await Timer(1, units="ns")
            return result
        await RisingEdge(dut.clk)
    raise AssertionError("host request was not granted")


@cocotb.test()
async def integrated_dma_copies_through_shared_scratchpad(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.host_req.value = 0
    dut.host_write.value = 0
    dut.host_addr.value = 0
    dut.host_wdata.value = 0
    dut.host_byte_en.value = 0
    dut.dma_start.value = 0
    dut.dma_src_addr.value = 0
    dut.dma_dst_addr.value = 0
    dut.dma_word_count.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())

    for _ in range(3):
        await RisingEdge(dut.clk)
    dut.rst_n.value = 1
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")

    source = [0x01234567, 0x89ABCDEF, 0x55AA33CC, 0xDEADBEEF]
    for i, value in enumerate(source):
        await host_access(dut, True, 8 + i, value)

    dut.dma_src_addr.value = 8
    dut.dma_dst_addr.value = 32
    dut.dma_word_count.value = len(source)
    dut.dma_start.value = 1
    await RisingEdge(dut.clk)
    dut.dma_start.value = 0

    # Issue a host read while DMA is active. This exercises the other
    # scratchpad client while the DMA is using client 1.
    dut.host_req.value = 1
    dut.host_write.value = 0
    dut.host_addr.value = 8
    dut.host_wdata.value = 0
    dut.host_byte_en.value = 0
    host_seen = False
    completed = False
    for _ in range(100):
        await RisingEdge(dut.clk)
        await Timer(1, units="ns")
        if int(dut.host_rsp_valid.value) and not host_seen:
            assert int(dut.host_rdata.value) == source[0]
            host_seen = True
            dut.host_req.value = 0
        if int(dut.dma_done.value):
            completed = True
            break
    assert host_seen, "host client did not receive a response during DMA activity"
    assert completed, "DMA did not complete"
    assert int(dut.dma_busy.value) == 0
    assert int(dut.dma_error.value) == 0
    dut.host_req.value = 0
    await RisingEdge(dut.clk)

    for i, expected in enumerate(source):
        actual = await host_access(dut, False, 32 + i)
        assert actual == expected, (
            f"destination word {32+i}: expected 0x{expected:08x}, got 0x{actual:08x}"
        )
