\`default_nettype none
module atlas_m6_dma_copy #(
 parameter integer ADDR_WIDTH=8
)(
 input logic clk, rst_n,
 input logic start,
 input logic [ADDR_WIDTH-1:0] src_addr, dst_addr,
 input logic [15:0] word_count,
 output logic busy, done, error,
 output logic mem_req, mem_write,
 output logic [ADDR_WIDTH-1:0] mem_addr,
 output logic [31:0] mem_wdata,
 output logic [3:0] mem_byte_en,
 input logic mem_ready, mem_rsp_valid,
 input logic [31:0] mem_rdata
);
 typedef enum logic [2:0] {IDLE, READ_REQ, READ_WAIT, WRITE_REQ, WRITE_WAIT} state_t;
 state_t state;
 logic [ADDR_WIDTH-1:0] src_next, dst_next;
 logic [15:0] remaining;
 logic [31:0] data_hold;
 always_comb begin
  mem_req=0; mem_write=0; mem_addr=src_next; mem_wdata=data_hold; mem_byte_en=4'hF;
  case(state)
   READ_REQ: begin mem_req=1; mem_write=0; mem_addr=src_next; end
   WRITE_REQ: begin mem_req=1; mem_write=1; mem_addr=dst_next; end
   default: begin end
  endcase
 end
 always_ff @(posedge clk) begin
  if (!rst_n) begin
   state<=IDLE; busy<=0; done<=0; error<=0;
   src_next<='0; dst_next<='0; remaining<='0; data_hold<='0;
  end else begin
   done<=0;
   case(state)
    IDLE: begin
     busy<=0;
     if(start) begin
      error<=0;
      if(word_count==0) begin done<=1; end
      else begin
       src_next<=src_addr; dst_next<=dst_addr; remaining<=word_count;
       busy<=1; state<=READ_REQ;
      end
     end
    end
    READ_REQ: if(mem_ready) state<=READ_WAIT;
    READ_WAIT: if(mem_rsp_valid) begin data_hold<=mem_rdata; state<=WRITE_REQ; end
    WRITE_REQ: if(mem_ready) state<=WRITE_WAIT;
    WRITE_WAIT: if(mem_rsp_valid) begin
     if(remaining==1) begin
      remaining<=0; busy<=0; done<=1; state<=IDLE;
     end else begin
      remaining<=remaining-1'b1;
      src_next<=src_next+1'b1; dst_next<=dst_next+1'b1;
      state<=READ_REQ;
     end
    end
    default: begin state<=IDLE; busy<=0; error<=1; end
   endcase
  end
 end
endmodule
\`default_nettype wire
