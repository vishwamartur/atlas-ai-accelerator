import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")


async def transact(dut, write, addr, data=0, byte_en=0xF):
    dut.bus_req.value = 1
    dut.bus_write.value = int(write)
    dut.bus_addr.value = addr
    dut.bus_wdata.value = data
    dut.bus_byte_en.value = byte_en
    await Timer(1, units="ns")
    assert int(dut.bus_ready.value) == 1
    await tick(dut)
    assert int(dut.bus_rsp_valid.value) == 1
    result = int(dut.bus_rdata.value)
    dut.bus_req.value = 0
    await tick(dut)
    assert int(dut.bus_rsp_valid.value) == 0
    return result


@cocotb.test()
async def register_programming_and_compute_command_lifecycle(dut):
    dut.clk.value = 0
    dut.rst_n.value = 0
    dut.bus_req.value = 0
    dut.bus_write.value = 0
    dut.bus_addr.value = 0
    dut.bus_wdata.value = 0
    dut.bus_byte_en.value = 0xF
    dut.compute_busy.value = 0
    dut.compute_done.value = 0
    dut.compute_error.value = 0
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    for _ in range(3):
        await tick(dut)
    dut.rst_n.value = 1
    await tick(dut)

    await transact(dut, True, 0x08, 0x12345678)
    await transact(dut, True, 0x0C, 0x00000024)
    await transact(dut, True, 0x10, 0x00000060)
    await transact(dut, True, 0x14, 3)
    # Byte enables update only selected lanes.
    await transact(dut, True, 0x08, 0x0000AA00, 0b0010)
    assert await transact(dut, False, 0x08) == 0x1234AA78
    assert await transact(dut, False, 0x0C) == 0x24
    assert await transact(dut, False, 0x10) == 0x60
    assert await transact(dut, False, 0x14) == 3

    await transact(dut, True, 0x00, 1, 0x1)
    assert int(dut.compute_start.value) == 1
    assert int(dut.matrix_a_base.value) == 0x78
    assert int(dut.matrix_b_base.value) == 0x24
    assert int(dut.result_base_addr.value) == 0x60
    assert int(dut.k_length.value) == 3
    assert (await transact(dut, False, 0x04) & 1) == 1

    # A completion pulse clears busy and sets sticky done.
    dut.compute_done.value = 1
    await tick(dut)
    dut.compute_done.value = 0
    status = await transact(dut, False, 0x04)
    assert status & 0b011 == 0b010

    # STATUS bits 1 and 2 are write-one-to-clear.
    await transact(dut, True, 0x04, 0b010, 0x1)
    assert (await transact(dut, False, 0x04) & 0b110) == 0

    # Invalid K is rejected locally; no compute pulse is emitted.
    await transact(dut, True, 0x14, 0)
    await transact(dut, True, 0x00, 1, 0x1)
    assert int(dut.compute_start.value) == 0
    status = await transact(dut, False, 0x04)
    assert status & 0b110 == 0b110

    # Clear error/done and verify a live core-busy condition blocks start.
    await transact(dut, True, 0x04, 0b110, 0x1)
    await transact(dut, True, 0x14, 2)
    dut.compute_busy.value = 1
    await transact(dut, True, 0x00, 1, 0x1)
    assert int(dut.compute_start.value) == 0
    assert (await transact(dut, False, 0x04) & 0b100) != 0
    dut.compute_busy.value = 0
