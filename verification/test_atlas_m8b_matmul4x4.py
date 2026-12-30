import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

async def tick(dut):
    await RisingEdge(dut.clk)
    await Timer(1, units="ns")

def unpack_matrix(raw):
    values=[]
    for i in range(16):
        value=(raw>>(32*i))&0xffffffff
        values.append(value-(1<<32) if value&0x80000000 else value)
    return [values[i:i+4] for i in range(0,16,4)]

def reference(a,b,k):
    return [[sum(a[r][x]*b[x][c] for x in range(k)) for c in range(4)] for r in range(4)]

async def reset(dut):
    dut.clk.value=0
    dut.rst_n.value=0
    dut.load_en.value=0
    dut.load_bank.value=0
    dut.load_addr.value=0
    dut.load_data.value=0
    dut.start.value=0
    dut.k_length.value=1
    cocotb.start_soon(Clock(dut.clk,10,units="ns").start())
    for _ in range(3):
        await tick(dut)
    dut.rst_n.value=1
    await tick(dut)

async def load_matrix(dut,a,b):
    dut.load_en.value=1
    for bank,matrix in ((0,a),(1,b)):
        dut.load_bank.value=bank
        for index,value in enumerate(sum(matrix,[])):
            dut.load_addr.value=index
            dut.load_data.value=value & 0xff
            await tick(dut)
    dut.load_en.value=0
    await tick(dut)

async def run_case(dut,a,b,k):
    await load_matrix(dut,a,b)
    dut.k_length.value=k
    dut.start.value=1
    await tick(dut)
    dut.start.value=0
    seen=0
    for _ in range(40):
        await tick(dut)
        seen |= int(dut.c_valid.value)
        if int(dut.done.value):
            break
    assert int(dut.done.value)==1
    assert int(dut.error.value)==0
    assert seen==0xffff, hex(seen)
    assert unpack_matrix(int(dut.c_matrix.value))==reference(a,b,k)

@cocotb.test()
async def buffered_matrix_multiply_k1_to_k4(dut):
    await reset(dut)
    rng=random.Random(0xA71A8B)
    for k in (1,2,3,4):
        for _ in range(8):
            a=[[rng.randint(-128,127) for _ in range(4)] for _ in range(4)]
            b=[[rng.randint(-128,127) for _ in range(4)] for _ in range(4)]
            await run_case(dut,a,b,k)

@cocotb.test()
async def rejects_invalid_k(dut):
    await reset(dut)
    dut.k_length.value=0
    dut.start.value=1
    await tick(dut)
    dut.start.value=0
    assert int(dut.done.value)==1
    assert int(dut.error.value)==1
    assert int(dut.busy.value)==0
    await tick(dut)
    dut.k_length.value=5
    dut.start.value=1
    await tick(dut)
    dut.start.value=0
    assert int(dut.done.value)==1
    assert int(dut.error.value)==1
