`default_nettype none
module atlas_m8d_matmul_subsystem #(
 parameter integer ADDR_WIDTH=8,
 parameter integer DEPTH=(1 << ADDR_WIDTH)
)(
 input logic clk, rst_n,
 input logic host_req, host_write,
 input logic [ADDR_WIDTH-1:0] host_addr,
 input logic [31:0] host_wdata,
 input logic [3:0] host_byte_en,
 output logic host_ready, host_rsp_valid,
 output logic [31:0] host_rdata,
 input logic dma_start,
 input logic [ADDR_WIDTH-1:0] dma_src_addr, dma_dst_addr,
 input logic [15:0] dma_word_count,
 output logic dma_busy, dma_done, dma_error,
 input logic compute_start,
 input logic [ADDR_WIDTH-1:0] matrix_a_base, matrix_b_base,
 input logic [ADDR_WIDTH-1:0] result_base_addr,
 input logic [15:0] k_length,
 output logic compute_busy, compute_done, compute_error,
 output logic [15:0] c_valid,
 output logic [511:0] c_matrix
);
 logic c2_req,c2_write,c2_ready,c2_rsp_valid;
 logic [ADDR_WIDTH-1:0] c2_addr;
 logic [31:0] c2_wdata,c2_rdata;
 logic [3:0] c2_byte_en;
 logic dma_mem_req,dma_mem_write,dma_mem_ready,dma_mem_rsp_valid;
 logic [ADDR_WIDTH-1:0] dma_mem_addr;
 logic [31:0] dma_mem_wdata,dma_mem_rdata;
 logic [3:0] dma_mem_byte_en;
 logic [2:0] load_state;
 logic [ADDR_WIDTH-1:0] a_base_latched,b_base_latched,result_base_latched;
 logic [15:0] k_latched;
 logic [2:0] word_index;
 logic [1:0] byte_index;
 logic [31:0] word_hold;
 logic mat_load_en,mat_load_bank;
 logic [3:0] mat_load_addr;
 logic signed [7:0] mat_load_data;
 logic mat_start,mat_busy,mat_done,mat_error;
 logic [15:0] mat_c_valid;
 logic [511:0] mat_c_matrix;
 logic compute_error_reg;
 logic wb_start,wb_busy,wb_done,wb_mem_req,wb_mem_write,wb_mem_ready,wb_mem_rsp_valid;
 logic [ADDR_WIDTH-1:0] wb_mem_addr;
 logic [31:0] wb_mem_wdata;
 logic [3:0] wb_mem_byte_en;
 localparam logic [2:0] L_IDLE=0,L_REQ=1,L_WAIT=2,L_UNPACK=3,L_START=4,L_MATWAIT=5,L_WBWAIT=6;

 assign c2_req = (load_state==L_REQ) || wb_mem_req;
 assign c2_write = wb_mem_req;
 assign c2_addr = wb_mem_req ? wb_mem_addr :
                  ((word_index<4) ? (a_base_latched + word_index) :
                                    (b_base_latched + (word_index-4)));
 assign c2_wdata = wb_mem_req ? wb_mem_wdata : 32'b0;
 assign c2_byte_en = wb_mem_req ? wb_mem_byte_en : 4'b0;
 assign wb_mem_ready = c2_ready;
 assign wb_mem_rsp_valid = c2_rsp_valid;
 assign mat_load_en=(load_state==L_UNPACK);
 assign mat_load_bank=(word_index>=4);
 assign mat_load_addr={word_index[1:0],byte_index};
 assign mat_load_data=word_hold[byte_index*8 +: 8];
 assign mat_start=(load_state==L_START);
 assign compute_busy=(load_state!=L_IDLE) || mat_busy || wb_busy;
 assign compute_error=compute_error_reg;
 assign c_valid=mat_c_valid;
 assign c_matrix=mat_c_matrix;

 atlas_m8c_scratchpad3 #(.ADDR_WIDTH(ADDR_WIDTH),.DEPTH(DEPTH)) u_memory(
  .clk(clk),.rst_n(rst_n),
  .client0_req(host_req),.client0_write(host_write),.client0_addr(host_addr),
  .client0_wdata(host_wdata),.client0_byte_en(host_byte_en),
  .client0_ready(host_ready),.client0_rsp_valid(host_rsp_valid),.client0_rdata(host_rdata),
  .client1_req(dma_mem_req),.client1_write(dma_mem_write),.client1_addr(dma_mem_addr),
  .client1_wdata(dma_mem_wdata),.client1_byte_en(dma_mem_byte_en),
  .client1_ready(dma_mem_ready),.client1_rsp_valid(dma_mem_rsp_valid),.client1_rdata(dma_mem_rdata),
  .client2_req(c2_req),.client2_write(c2_write),.client2_addr(c2_addr),
  .client2_wdata(c2_wdata),.client2_byte_en(c2_byte_en),
  .client2_ready(c2_ready),.client2_rsp_valid(c2_rsp_valid),.client2_rdata(c2_rdata)
 );
 atlas_m6_dma_copy #(.ADDR_WIDTH(ADDR_WIDTH)) u_dma(
  .clk(clk),.rst_n(rst_n),.start(dma_start),.src_addr(dma_src_addr),.dst_addr(dma_dst_addr),
  .word_count(dma_word_count),.busy(dma_busy),.done(dma_done),.error(dma_error),
  .mem_req(dma_mem_req),.mem_write(dma_mem_write),.mem_addr(dma_mem_addr),
  .mem_wdata(dma_mem_wdata),.mem_byte_en(dma_mem_byte_en),.mem_ready(dma_mem_ready),
  .mem_rsp_valid(dma_mem_rsp_valid),.mem_rdata(dma_mem_rdata)
 );
 atlas_m8b_matmul4x4 u_matmul(
  .clk(clk),.rst_n(rst_n),.load_en(mat_load_en),.load_bank(mat_load_bank),
  .load_addr(mat_load_addr),.load_data(mat_load_data),.start(mat_start),.k_length(k_latched),
  .busy(mat_busy),.done(mat_done),.error(mat_error),.c_valid(mat_c_valid),.c_matrix(mat_c_matrix)
 );
 atlas_m8e_result_writeback #(.ADDR_WIDTH(ADDR_WIDTH)) u_writeback(
  .clk(clk),.rst_n(rst_n),.start(wb_start),.base_addr(result_base_latched),
  .result_matrix(mat_c_matrix),.busy(wb_busy),.done(wb_done),
  .mem_req(wb_mem_req),.mem_write(wb_mem_write),.mem_addr(wb_mem_addr),
  .mem_wdata(wb_mem_wdata),.mem_byte_en(wb_mem_byte_en),
  .mem_ready(wb_mem_ready),.mem_rsp_valid(wb_mem_rsp_valid)
 );

 always_ff @(posedge clk) begin
  if(!rst_n) begin
   load_state<=L_IDLE; a_base_latched<='0; b_base_latched<='0; result_base_latched<='0;
   k_latched<='0; word_index<='0; byte_index<='0; word_hold<='0;
   compute_done<=0; compute_error_reg<=0; wb_start<=0;
  end else begin
   compute_done<=0;
   wb_start<=0;
   case(load_state)
    L_IDLE: if(compute_start) begin
     compute_error_reg<=0;
     if(k_length==0 || k_length>4) begin compute_done<=1; compute_error_reg<=1; end
     else begin
      a_base_latched<=matrix_a_base; b_base_latched<=matrix_b_base;
      result_base_latched<=result_base_addr;
      k_latched<=k_length; word_index<=0; load_state<=L_REQ;
     end
    end
    L_REQ: if(c2_ready) load_state<=L_WAIT;
    L_WAIT: if(c2_rsp_valid) begin
     word_hold<=c2_rdata; byte_index<=0; load_state<=L_UNPACK;
    end
    L_UNPACK: begin
     if(byte_index==3) begin
      byte_index<=0;
      if(word_index==7) load_state<=L_START;
      else begin word_index<=word_index+1'b1; load_state<=L_REQ; end
     end else byte_index<=byte_index+1'b1;
     if(word_index==7 && byte_index==3) load_state<=L_START;
    end
    L_START: load_state<=L_MATWAIT;
    L_MATWAIT: if(mat_done) begin
     if(mat_error) begin compute_done<=1; compute_error_reg<=1; load_state<=L_IDLE; end
     else begin wb_start<=1; load_state<=L_WBWAIT; end
    end
    L_WBWAIT: if(wb_done) begin compute_done<=1; load_state<=L_IDLE; end
    default: load_state<=L_IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
