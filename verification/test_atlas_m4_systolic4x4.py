import random
import cocotb
from cocotb.triggers import Timer

async def tick(dut):
    dut.clk.value=0
    await Timer(5, units="ns")
    dut.clk.value=1
    await Timer(5, units="ns")

def pack_i8(values):
    return sum((value & 0xFF) << (8*i) for i,value in enumerate(values))

def unpack_matrix(signal):
    raw=int(signal.value); vals=[]
    for i in range(16):
        v=(raw>>(32*i))&0xffffffff
        vals.append(v-(1<<32) if v&0x80000000 else v)
    return [vals[i:i+4] for i in range(0,16,4)]

def reference(a,b):
    out=[]
    for r in range(4):
        row=[]
        for c in range(4):
            x=sum(a[r][k]*b[k][c] for k in range(len(a[0]))) & 0xffffffff
            row.append(x-(1<<32) if x&0x80000000 else x)
        out.append(row)
    return out

async def reset(dut):
    dut.rst_n.value=0; dut.start.value=0; dut.k_length.value=1
    dut.a_valid.value=0; dut.b_valid.value=0; dut.a_west.value=0; dut.b_north.value=0
    await tick(dut); dut.rst_n.value=1; await tick(dut)

async def run_case(dut,a,b):
    k_len=len(a[0]); dut.start.value=1; dut.k_length.value=k_len
    dut.a_valid.value=0; dut.b_valid.value=0
    await tick(dut); dut.start.value=0
    observed=0
    for cycle in range(k_len+7):
        av=[0]*4; bv=[0]*4; avals=[0]*4; bvals=[0]*4
        for row in range(4):
            k=cycle-row
            if 0<=k<k_len: av[row]=1; avals[row]=a[row][k]
        for col in range(4):
            k=cycle-col
            if 0<=k<k_len: bv[col]=1; bvals[col]=b[k][col]
        dut.a_valid.value=sum(x<<i for i,x in enumerate(av))
        dut.b_valid.value=sum(x<<i for i,x in enumerate(bv))
        dut.a_west.value=pack_i8(avals); dut.b_north.value=pack_i8(bvals)
        await tick(dut); observed |= int(dut.c_valid.value)
        expected=0
        for row in range(4):
            for col in range(4):
                if cycle==k_len-1+row+col: expected |= 1<<(row*4+col)
        assert int(dut.c_valid.value)==expected, (k_len,cycle,hex(int(dut.c_valid.value)),hex(expected))
    assert observed==0xffff
    assert unpack_matrix(dut.c_matrix)==reference(a,b)

@cocotb.test()
async def runtime_k_directed_and_random(dut):
    await reset(dut); rng=random.Random(0xA71A54)
    for k_len in (1,2,4,7,16):
        for _ in range(4):
            a=[[rng.randint(-128,127) for _ in range(k_len)] for _ in range(4)]
            b=[[rng.randint(-128,127) for _ in range(4)] for _ in range(k_len)]
            await run_case(dut,a,b)
