import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")

@cocotb.test()
async def sequences_dma_then_compute_and_latches_command(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.cmd_start.value = 0
    dut.cmd_src_addr.value = 0
    dut.cmd_dst_addr.value = 0
    dut.cmd_word_count.value = 0
    dut.cmd_k_length.value = 0
    dut.dma_busy.value = 0
    dut.dma_done.value = 0
    dut.dma_error.value = 0
    dut.compute_done.value = 0
    dut.compute_error.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(3):
        await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

    dut.cmd_src_addr.value = 12
    dut.cmd_dst_addr.value = 44
    dut.cmd_word_count.value = 9
    dut.cmd_k_length.value = 7
    dut.cmd_start.value = 1
    await tick(dut)
    dut.cmd_start.value = 0
    assert int(dut.busy.value) == 1
    assert int(dut.dma_start.value) == 1
    assert int(dut.compute_start.value) == 0
    assert int(dut.dma_src_addr.value) == 12
    assert int(dut.dma_dst_addr.value) == 44
    assert int(dut.dma_word_count.value) == 9

    # Inputs may change after acceptance; the descriptor remains latched.
    dut.cmd_src_addr.value = 1
    dut.cmd_dst_addr.value = 2
    dut.cmd_word_count.value = 3
    dut.cmd_k_length.value = 4
    await tick(dut)
    assert int(dut.dma_start.value) == 0
    assert int(dut.dma_src_addr.value) == 12
    assert int(dut.dma_dst_addr.value) == 44

    # DMA completion advances to a one-cycle compute-start pulse.
    dut.dma_done.value = 1
    await tick(dut)
    dut.dma_done.value = 0
    assert int(dut.compute_start.value) == 1
    assert int(dut.compute_k_length.value) == 7
    await tick(dut)
    assert int(dut.compute_start.value) == 0
    assert int(dut.busy.value) == 1

    dut.compute_done.value = 1
    await tick(dut)
    dut.compute_done.value = 0
    assert int(dut.done.value) == 1
    assert int(dut.error.value) == 0
    await tick(dut)
    assert int(dut.done.value) == 0
    assert int(dut.busy.value) == 0

@cocotb.test()
async def reports_dma_and_compute_errors(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    for name in ("cmd_start", "cmd_src_addr", "cmd_dst_addr",
                 "cmd_word_count", "cmd_k_length", "dma_busy",
                 "dma_done", "dma_error", "compute_done", "compute_error"):
        getattr(dut, name).value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(2):
        await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

    dut.cmd_start.value = 1
    await tick(dut)
    dut.cmd_start.value = 0
    await tick(dut)
    dut.dma_error.value = 1
    await tick(dut)
    dut.dma_error.value = 0
    assert int(dut.done.value) == 1
    assert int(dut.error.value) == 1
    await tick(dut)
    assert int(dut.busy.value) == 0

    # A new command clears sticky error and reaches the compute endpoint.
    dut.cmd_start.value = 1
    await tick(dut)
    dut.cmd_start.value = 0
    await tick(dut)
    dut.dma_done.value = 1
    await tick(dut)
    dut.dma_done.value = 0
    await tick(dut)
    dut.compute_error.value = 1
    await tick(dut)
    dut.compute_error.value = 0
    assert int(dut.done.value) == 1
    assert int(dut.error.value) == 1
