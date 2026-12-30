`default_nettype none
// M8e: writes one completed 4x4 INT32 result matrix to a word-addressed memory port.
module atlas_m8e_result_writeback #(
    parameter integer ADDR_WIDTH = 8
) (
    input  logic                  clk,
    input  logic                  rst_n,
    input  logic                  start,
    input  logic [ADDR_WIDTH-1:0] base_addr,
    input  logic [511:0]          result_matrix,
    output logic                  busy,
    output logic                  done,
    output logic                  mem_req,
    output logic                  mem_write,
    output logic [ADDR_WIDTH-1:0] mem_addr,
    output logic [31:0]           mem_wdata,
    output logic [3:0]            mem_byte_en,
    input  logic                  mem_ready,
    input  logic                  mem_rsp_valid
);
    typedef enum logic [1:0] {IDLE, REQUEST, RESPONSE} state_t;
    state_t state;
    logic [ADDR_WIDTH-1:0] base_latched;
    logic [511:0] matrix_latched;
    logic [3:0] word_index;

    assign busy = (state != IDLE);
    assign mem_req = (state == REQUEST);
    assign mem_write = 1'b1;
    assign mem_addr = base_latched + ADDR_WIDTH'(word_index);
    assign mem_wdata = matrix_latched[word_index*32 +: 32];
    assign mem_byte_en = 4'b1111;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state <= IDLE;
            base_latched <= '0;
            matrix_latched <= '0;
            word_index <= '0;
            done <= 1'b0;
        end else begin
            done <= 1'b0;
            case (state)
                IDLE: begin
                    if (start) begin
                        base_latched <= base_addr;
                        matrix_latched <= result_matrix;
                        word_index <= 0;
                        state <= REQUEST;
                    end
                end
                REQUEST: begin
                    if (mem_ready)
                        state <= RESPONSE;
                end
                RESPONSE: begin
                    if (mem_rsp_valid) begin
                        if (word_index == 4'd15) begin
                            done <= 1'b1;
                            state <= IDLE;
                        end else begin
                            word_index <= word_index + 1'b1;
                            state <= REQUEST;
                        end
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
`default_nettype wire
