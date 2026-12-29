import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

@cocotb.test()
async def dma_copies_words_and_handles_stalls(dut):
    dut.clk.value=0
    dut.rst_n.value=0
    dut.start.value=0
    dut.src_addr.value=0
    dut.dst_addr.value=0
    dut.word_count.value=0
    dut.mem_ready.value=0
    dut.mem_rsp_valid.value=0
    dut.mem_rdata.value=0
    cocotb.start_soon(Clock(dut.clk,10,units="ns").start())
    for _ in range(3): await RisingEdge(dut.clk)
    dut.rst_n.value=1
    await RisingEdge(dut.clk)

    # Zero words completes without issuing a bus request.
    dut.start.value=1
    await RisingEdge(dut.clk)
    dut.start.value=0
    await Timer(1,units="ns")
    assert int(dut.done.value)==1
    assert int(dut.mem_req.value)==0

    memory={i:((i*0x1020304)^0xA5A55A5A)&0xFFFFFFFF for i in range(64)}
    original={i:memory[i] for i in range(10,14)}
    dut.src_addr.value=10
    dut.dst_addr.value=30
    dut.word_count.value=4
    dut.start.value=1
    await RisingEdge(dut.clk)
    dut.start.value=0

    pending=None
    for _ in range(100):
        await Timer(1,units="ns")
        req=int(dut.mem_req.value)
        ready=int(dut.mem_ready.value)
        wr=int(dut.mem_write.value)
        addr=int(dut.mem_addr.value)
        wdata=int(dut.mem_wdata.value)
        dut.mem_rsp_valid.value=0
        if req and ready:
            if wr:
                memory[addr]=wdata
                pending=("write",0)
            else:
                pending=("read",memory.get(addr,0))
        await RisingEdge(dut.clk)
        if pending:
            kind,val=pending
            dut.mem_rsp_valid.value=1
            if kind=="read": dut.mem_rdata.value=val
            pending=None
        else:
            dut.mem_rsp_valid.value=0
        await Timer(1,units="ns")
        if int(dut.done.value):
            break
    assert int(dut.done.value)==1
    assert int(dut.busy.value)==0
    for i in range(4):
        assert memory[30+i]==original[10+i]

    # Ready low must hold the request and its payload stable.
    dut.src_addr.value=1; dut.dst_addr.value=50; dut.word_count.value=1
    dut.start.value=1
    await RisingEdge(dut.clk); dut.start.value=0
    await Timer(1,units="ns")
    assert int(dut.mem_req.value)==1
    stalled_addr=int(dut.mem_addr.value)
    for _ in range(3):
        await RisingEdge(dut.clk)
        await Timer(1,units="ns")
        assert int(dut.mem_req.value)==1
        assert int(dut.mem_addr.value)==stalled_addr
    dut.mem_ready.value=1
    await RisingEdge(dut.clk)
    dut.mem_ready.value=0
    await RisingEdge(dut.clk)
    dut.mem_rsp_valid.value=1
    dut.mem_rdata.value=memory[1]
    await RisingEdge(dut.clk)
    dut.mem_rsp_valid.value=0
    await Timer(1,units="ns")
    assert int(dut.mem_write.value)==1
    assert int(dut.mem_req.value)==1
