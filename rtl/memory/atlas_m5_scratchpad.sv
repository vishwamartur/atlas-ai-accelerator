\`default_nettype none
module atlas_m5_scratchpad #(
 parameter integer ADDR_WIDTH=8,
 parameter integer DEPTH=(1 << ADDR_WIDTH)
)(
 input logic clk, rst_n,
 input logic client0_req, client0_write,
 input logic [ADDR_WIDTH-1:0] client0_addr,
 input logic [31:0] client0_wdata,
 input logic [3:0] client0_byte_en,
 output logic client0_ready, client0_rsp_valid,
 output logic [31:0] client0_rdata,
 input logic client1_req, client1_write,
 input logic [ADDR_WIDTH-1:0] client1_addr,
 input logic [31:0] client1_wdata,
 input logic [3:0] client1_byte_en,
 output logic client1_ready, client1_rsp_valid,
 output logic [31:0] client1_rdata
);
 logic [31:0] mem [0:DEPTH-1];
 logic prefer_client1, grant0, grant1;
 logic [ADDR_WIDTH-1:0] grant_addr;
 logic [31:0] grant_wdata;
 logic [3:0] grant_byte_en;
 logic grant_write;
 always_comb begin
  grant0=0; grant1=0;
  if (client0_req && client1_req) begin
   grant1=prefer_client1; grant0=!prefer_client1;
  end else if (client0_req) grant0=1;
  else if (client1_req) grant1=1;
  client0_ready=grant0; client1_ready=grant1;
  grant_addr=grant0 ? client0_addr : client1_addr;
  grant_wdata=grant0 ? client0_wdata : client1_wdata;
  grant_byte_en=grant0 ? client0_byte_en : client1_byte_en;
  grant_write=grant0 ? client0_write : client1_write;
 end
 always_ff @(posedge clk) begin
  if (!rst_n) begin
   prefer_client1<=0; client0_rsp_valid<=0; client1_rsp_valid<=0;
   client0_rdata<=0; client1_rdata<=0;
  end else begin
   client0_rsp_valid<=0; client1_rsp_valid<=0;
   if (grant0 || grant1) begin
    if (grant_write)
     for (integer lane=0; lane<4; lane=lane+1)
      if (grant_byte_en[lane]) mem[grant_addr][lane*8 +: 8]<=grant_wdata[lane*8 +: 8];
    if (grant0) begin
     client0_rsp_valid<=1;
     if (!client0_write) client0_rdata<=mem[client0_addr];
     prefer_client1<=1;
    end else begin
     client1_rsp_valid<=1;
     if (!client1_write) client1_rdata<=mem[client1_addr];
     prefer_client1<=0;
    end
   end
  end
 end
\`ifndef SYNTHESIS
 initial if (DEPTH != (1 << ADDR_WIDTH)) $error("DEPTH must equal 2**ADDR_WIDTH");
\`endif
endmodule
\`default_nettype wire
