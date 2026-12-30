import cocotb
from cocotb.triggers import RisingEdge, Timer

def drive_idle(dut):
    for i in range(3):
        for suffix in ("req","write","addr","wdata","byte_en"):
            getattr(dut,f"client{i}_{suffix}").value=0

async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1,units="ns")

@cocotb.test()
async def three_client_scratchpad_protocol(dut):
    dut.clk.value=0; dut.rst_n.value=0; drive_idle(dut)
    for _ in range(2): await tick(dut)
    dut.rst_n.value=1; await tick(dut)
    for i,value in enumerate((0x11223344,0x55667788,0x99AABBCC)):
        getattr(dut,f"client{i}_req").value=1
        getattr(dut,f"client{i}_write").value=1
        getattr(dut,f"client{i}_addr").value=10+i
        getattr(dut,f"client{i}_wdata").value=value
        getattr(dut,f"client{i}_byte_en").value=15
        await Timer(1,units="ns")
        assert int(getattr(dut,f"client{i}_ready").value)==1
        await tick(dut)
        assert int(getattr(dut,f"client{i}_rsp_valid").value)==1
        drive_idle(dut); await tick(dut)
    for client,addr,expected in ((2,10,0x11223344),(0,11,0x55667788),(1,12,0x99AABBCC)):
        getattr(dut,f"client{client}_req").value=1
        getattr(dut,f"client{client}_write").value=0
        getattr(dut,f"client{client}_addr").value=addr
        await tick(dut)
        assert int(getattr(dut,f"client{client}_rsp_valid").value)==1
        assert int(getattr(dut,f"client{client}_rdata").value)==expected
        drive_idle(dut); await tick(dut)
    dut.client2_req.value=1; dut.client2_write.value=1
    dut.client2_addr.value=10; dut.client2_wdata.value=0x0000EE00; dut.client2_byte_en.value=2
    await tick(dut); drive_idle(dut); await tick(dut)
    dut.client0_req.value=1; dut.client0_addr.value=10; dut.client0_write.value=0
    await tick(dut)
    assert int(dut.client0_rdata.value)==0x1122EE44
    drive_idle(dut); await tick(dut)
    for i in range(3):
        getattr(dut,f"client{i}_req").value=1
        getattr(dut,f"client{i}_write").value=0
        getattr(dut,f"client{i}_addr").value=10+i
    observed=[]
    for _ in range(9):
        await Timer(1,units="ns")
        grants=[int(getattr(dut,f"client{i}_ready").value) for i in range(3)]
        assert sum(grants)==1
        observed.append(grants.index(1))
        await tick(dut)
    assert observed==[1,2,0,1,2,0,1,2,0], observed
    drive_idle(dut); await tick(dut)
