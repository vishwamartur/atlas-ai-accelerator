`default_nettype none
module atlas_m6_dma_subsystem #(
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
 output logic dma_busy, dma_done, dma_error
);
 logic dma_mem_req, dma_mem_write, dma_mem_ready, dma_mem_rsp_valid;
 logic [ADDR_WIDTH-1:0] dma_mem_addr;
 logic [31:0] dma_mem_wdata, dma_mem_rdata;
 logic [3:0] dma_mem_byte_en;

 atlas_m5_scratchpad #(.ADDR_WIDTH(ADDR_WIDTH), .DEPTH(DEPTH)) u_scratchpad (
  .clk(clk), .rst_n(rst_n),
  .client0_req(host_req), .client0_write(host_write),
  .client0_addr(host_addr), .client0_wdata(host_wdata),
  .client0_byte_en(host_byte_en),
  .client0_ready(host_ready), .client0_rsp_valid(host_rsp_valid),
  .client0_rdata(host_rdata),
  .client1_req(dma_mem_req), .client1_write(dma_mem_write),
  .client1_addr(dma_mem_addr), .client1_wdata(dma_mem_wdata),
  .client1_byte_en(dma_mem_byte_en),
  .client1_ready(dma_mem_ready), .client1_rsp_valid(dma_mem_rsp_valid),
  .client1_rdata(dma_mem_rdata)
 );

 atlas_m6_dma_copy #(.ADDR_WIDTH(ADDR_WIDTH)) u_dma (
  .clk(clk), .rst_n(rst_n),
  .start(dma_start), .src_addr(dma_src_addr), .dst_addr(dma_dst_addr),
  .word_count(dma_word_count),
  .busy(dma_busy), .done(dma_done), .error(dma_error),
  .mem_req(dma_mem_req), .mem_write(dma_mem_write),
  .mem_addr(dma_mem_addr), .mem_wdata(dma_mem_wdata),
  .mem_byte_en(dma_mem_byte_en),
  .mem_ready(dma_mem_ready), .mem_rsp_valid(dma_mem_rsp_valid),
  .mem_rdata(dma_mem_rdata)
 );
endmodule
`default_nettype wire
