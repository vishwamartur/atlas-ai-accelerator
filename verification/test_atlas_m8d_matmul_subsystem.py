import cocotb, random
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer

async def tick(d):
 await RisingEdge(d.clk); await Timer(1,units="ns")

async def host_write(d,addr,data):
 d.host_req.value=1; d.host_write.value=1; d.host_addr.value=addr
 d.host_wdata.value=data; d.host_byte_en.value=15
 while True:
  await Timer(1,units="ns")
  if int(d.host_ready.value): break
  await tick(d)
 await tick(d)
 assert int(d.host_rsp_valid.value)==1
 d.host_req.value=0; await tick(d)

async def host_read(d,addr):
 d.host_req.value=1; d.host_write.value=0; d.host_addr.value=addr
 d.host_wdata.value=0; d.host_byte_en.value=0
 while True:
  await Timer(1,units="ns")
  if int(d.host_ready.value): break
  await tick(d)
 await tick(d)
 assert int(d.host_rsp_valid.value)==1
 value=int(d.host_rdata.value)
 d.host_req.value=0; await tick(d)
 return value

def pack(m):
 flat=sum(m,[])
 return [sum((flat[i*4+j]&255)<<(8*j) for j in range(4)) for i in range(4)]

def ref(a,b,k):
 return [[sum(a[r][x]*b[x][c] for x in range(k)) for c in range(4)] for r in range(4)]

def unpack(raw):
 vals=[]
 for i in range(16):
  x=(raw>>(32*i))&0xffffffff
  vals.append(x-(1<<32) if x&0x80000000 else x)
 return [vals[i:i+4] for i in range(0,16,4)]

@cocotb.test()
async def scratchpad_compute_and_result_readback(d):
 d.clk.value=0; d.rst_n.value=0
 for n in ("host_req","host_write","host_addr","host_wdata","host_byte_en","dma_start","dma_src_addr","dma_dst_addr","dma_word_count","compute_start","matrix_a_base","matrix_b_base","result_base_addr","k_length"):
  getattr(d,n).value=0
 cocotb.start_soon(Clock(d.clk,10,units="ns").start())
 for _ in range(3): await tick(d)
 d.rst_n.value=1; await tick(d)
 rng=random.Random(0xA71D)
 for k in (1,2,3,4):
  a=[[rng.randint(-8,8) for _ in range(4)] for _ in range(4)]
  b=[[rng.randint(-8,8) for _ in range(4)] for _ in range(4)]
  for i,w in enumerate(pack(a)): await host_write(d,16+i,w)
  for i,w in enumerate(pack(b)): await host_write(d,24+i,w)
  d.matrix_a_base.value=16; d.matrix_b_base.value=24
  d.result_base_addr.value=64; d.k_length.value=k
  d.compute_start.value=1; await tick(d); d.compute_start.value=0
  for _ in range(200):
   await tick(d)
   if int(d.compute_done.value): break
  assert int(d.compute_done.value)==1
  assert int(d.compute_error.value)==0
  expected=ref(a,b,k)
  assert unpack(int(d.c_matrix.value))==expected
  stored=[await host_read(d,64+i) for i in range(16)]
  assert unpack(sum(word<<(32*i) for i,word in enumerate(stored)))==expected
