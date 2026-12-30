`default_nettype none
module atlas_m8c_scratchpad3 #(parameter integer ADDR_WIDTH=8, parameter integer DEPTH=(1 << ADDR_WIDTH)) (
 input logic clk, rst_n,
 input logic client0_req, client0_write, input logic [ADDR_WIDTH-1:0] client0_addr,
 input logic [31:0] client0_wdata, input logic [3:0] client0_byte_en,
 output logic client0_ready, client0_rsp_valid, output logic [31:0] client0_rdata,
 input logic client1_req, client1_write, input logic [ADDR_WIDTH-1:0] client1_addr,
 input logic [31:0] client1_wdata, input logic [3:0] client1_byte_en,
 output logic client1_ready, client1_rsp_valid, output logic [31:0] client1_rdata,
 input logic client2_req, client2_write, input logic [ADDR_WIDTH-1:0] client2_addr,
 input logic [31:0] client2_wdata, input logic [3:0] client2_byte_en,
 output logic client2_ready, client2_rsp_valid, output logic [31:0] client2_rdata
);
 logic [31:0] mem [0:DEPTH-1];
 logic [1:0] next_priority;
 logic [2:0] grant;
 logic [ADDR_WIDTH-1:0] selected_addr;
 logic [31:0] selected_wdata;
 logic [3:0] selected_byte_en;
 logic selected_write;
 always_comb begin
  grant=3'b000;
  case(next_priority)
   2'd1: begin
    if(client1_req) grant[1]=1; else if(client2_req) grant[2]=1; else if(client0_req) grant[0]=1;
   end
   2'd2: begin
    if(client2_req) grant[2]=1; else if(client0_req) grant[0]=1; else if(client1_req) grant[1]=1;
   end
   default: begin
    if(client0_req) grant[0]=1; else if(client1_req) grant[1]=1; else if(client2_req) grant[2]=1;
   end
  endcase
  client0_ready=grant[0]; client1_ready=grant[1]; client2_ready=grant[2];
  selected_addr=client0_addr; selected_wdata=client0_wdata;
  selected_byte_en=client0_byte_en; selected_write=client0_write;
  if(grant[1]) begin
   selected_addr=client1_addr; selected_wdata=client1_wdata;
   selected_byte_en=client1_byte_en; selected_write=client1_write;
  end else if(grant[2]) begin
   selected_addr=client2_addr; selected_wdata=client2_wdata;
   selected_byte_en=client2_byte_en; selected_write=client2_write;
  end
 end
 always_ff @(posedge clk) begin
  if(!rst_n) begin
   next_priority<=0; client0_rsp_valid<=0; client1_rsp_valid<=0; client2_rsp_valid<=0;
   client0_rdata<=0; client1_rdata<=0; client2_rdata<=0;
  end else begin
   client0_rsp_valid<=0; client1_rsp_valid<=0; client2_rsp_valid<=0;
   if(|grant) begin
    if(selected_write)
     for(integer lane=0;lane<4;lane=lane+1)
      if(selected_byte_en[lane]) mem[selected_addr][lane*8 +: 8]<=selected_wdata[lane*8 +: 8];
    if(grant[0]) begin
     client0_rsp_valid<=1; if(!client0_write) client0_rdata<=mem[client0_addr]; next_priority<=1;
    end else if(grant[1]) begin
     client1_rsp_valid<=1; if(!client1_write) client1_rdata<=mem[client1_addr]; next_priority<=2;
    end else begin
     client2_rsp_valid<=1; if(!client2_write) client2_rdata<=mem[client2_addr]; next_priority<=0;
    end
   end
  end
 end
`ifndef SYNTHESIS
 initial if(DEPTH != (1 << ADDR_WIDTH)) $error("DEPTH must equal 2**ADDR_WIDTH");
`endif
endmodule
`default_nettype wire
