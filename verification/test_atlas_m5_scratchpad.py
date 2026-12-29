import cocotb
from cocotb.triggers import RisingEdge, Timer

async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")

def idle(dut):
    for n in ("client0_req","client0_write","client0_addr","client0_wdata","client0_byte_en",
              "client1_req","client1_write","client1_addr","client1_wdata","client1_byte_en"):
        getattr(dut,n).value=0

@cocotb.test()
async def scratchpad_protocol_and_arbitration(dut):
    dut.clk.value=0; dut.rst_n.value=0; idle(dut)
    for _ in range(2): await tick(dut)
    dut.rst_n.value=1; await tick(dut)

    dut.client0_req.value=1; dut.client0_write.value=1
    dut.client0_addr.value=3; dut.client0_wdata.value=0x11223344; dut.client0_byte_en.value=15
    await Timer(1,units="ns")
    assert int(dut.client0_ready.value)==1
    await tick(dut); assert int(dut.client0_rsp_valid.value)==1
    dut.client0_req.value=0; await tick(dut)

    dut.client1_req.value=1; dut.client1_write.value=0; dut.client1_addr.value=3
    dut.client1_byte_en.value=0
    await Timer(1,units="ns")
    assert int(dut.client1_ready.value)==1
    await tick(dut)
    assert int(dut.client1_rsp_valid.value)==1
    assert int(dut.client1_rdata.value)==0x11223344
    dut.client1_req.value=0; await tick(dut)

    dut.client0_req.value=1; dut.client0_write.value=1; dut.client0_addr.value=3
    dut.client0_wdata.value=0x0000AA00; dut.client0_byte_en.value=2
    await tick(dut); dut.client0_req.value=0; await tick(dut)
    dut.client1_req.value=1; dut.client1_write.value=0; dut.client1_addr.value=3
    await tick(dut)
    assert int(dut.client1_rdata.value)==0x1122AA44
    dut.client1_req.value=0; await tick(dut)

    dut.client0_req.value=1; dut.client0_write.value=1; dut.client0_addr.value=4
    dut.client0_wdata.value=0xC0C0C0C0; dut.client0_byte_en.value=15
    dut.client1_req.value=1; dut.client1_write.value=1; dut.client1_addr.value=5
    dut.client1_wdata.value=0xD1D1D1D1; dut.client1_byte_en.value=15
    grants=[]
    for _ in range(6):
        await Timer(1,units="ns")
        g0=int(dut.client0_ready.value); g1=int(dut.client1_ready.value)
        assert g0 ^ g1
        grants.append((g0,g1)); await tick(dut)
    assert grants==[(1,0),(0,1),(1,0),(0,1),(1,0),(0,1)]

    idle(dut); await tick(dut)
    dut.client0_req.value=1; dut.client0_addr.value=4; dut.client0_write.value=0
    await tick(dut); assert int(dut.client0_rdata.value)==0xC0C0C0C0
    dut.client0_req.value=0; await tick(dut)
    dut.client1_req.value=1; dut.client1_addr.value=5; dut.client1_write.value=0
    await tick(dut); assert int(dut.client1_rdata.value)==0xD1D1D1D1
