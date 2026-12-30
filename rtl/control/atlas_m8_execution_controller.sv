`default_nettype none

// M8a: command sequencer for one DMA preparation followed by one M4 compute run.
// Operand stream formatting and delivery to M4 remain external in this milestone.
module atlas_m8_execution_controller #(
    parameter integer ADDR_WIDTH = 8
) (
    input  logic clk,
    input  logic rst_n,
    input  logic cmd_start,
    input  logic [ADDR_WIDTH-1:0] cmd_src_addr,
    input  logic [ADDR_WIDTH-1:0] cmd_dst_addr,
    input  logic [15:0] cmd_word_count,
    input  logic [15:0] cmd_k_length,

    output logic dma_start,
    output logic [ADDR_WIDTH-1:0] dma_src_addr,
    output logic [ADDR_WIDTH-1:0] dma_dst_addr,
    output logic [15:0] dma_word_count,
    input  logic dma_busy,
    input  logic dma_done,
    input  logic dma_error,

    output logic compute_start,
    output logic [15:0] compute_k_length,
    input  logic compute_done,
    input  logic compute_error,

    output logic busy,
    output logic done,
    output logic error
);
    typedef enum logic [2:0] {
        IDLE, DMA_LAUNCH, DMA_WAIT, COMPUTE_LAUNCH, COMPUTE_WAIT
    } state_t;

    state_t state;
    logic [ADDR_WIDTH-1:0] src_latched, dst_latched;
    logic [15:0] words_latched, k_latched;

    always_comb begin
        dma_start = (state == DMA_LAUNCH);
        compute_start = (state == COMPUTE_LAUNCH);
        dma_src_addr = src_latched;
        dma_dst_addr = dst_latched;
        dma_word_count = words_latched;
        compute_k_length = k_latched;
        busy = (state != IDLE);
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state <= IDLE;
            src_latched <= '0;
            dst_latched <= '0;
            words_latched <= '0;
            k_latched <= '0;
            done <= 1'b0;
            error <= 1'b0;
        end else begin
            done <= 1'b0;
            case (state)
                IDLE: begin
                    if (cmd_start) begin
                        src_latched <= cmd_src_addr;
                        dst_latched <= cmd_dst_addr;
                        words_latched <= cmd_word_count;
                        k_latched <= cmd_k_length;
                        error <= 1'b0;
                        state <= DMA_LAUNCH;
                    end
                end
                DMA_LAUNCH: state <= DMA_WAIT;
                DMA_WAIT: begin
                    if (dma_error) begin
                        error <= 1'b1;
                        done <= 1'b1;
                        state <= IDLE;
                    end else if (dma_done) begin
                        state <= COMPUTE_LAUNCH;
                    end
                end
                COMPUTE_LAUNCH: state <= COMPUTE_WAIT;
                COMPUTE_WAIT: begin
                    if (compute_error) begin
                        error <= 1'b1;
                        done <= 1'b1;
                        state <= IDLE;
                    end else if (compute_done) begin
                        done <= 1'b1;
                        state <= IDLE;
                    end
                end
                default: begin
                    error <= 1'b1;
                    done <= 1'b1;
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule

`default_nettype wire
