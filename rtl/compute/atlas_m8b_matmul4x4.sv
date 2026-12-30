`default_nettype none

// M8b: 4x4 INT8 matrix buffer, automatic wavefront feeder, and M4 core.
module atlas_m8b_matmul4x4 (
    input logic clk,
    input logic rst_n,
    input logic load_en,
    input logic load_bank, // 0 = A, 1 = B
    input logic [3:0] load_addr, // row-major element index
    input logic signed [7:0] load_data,
    input logic start,
    input logic [15:0] k_length,
    output logic busy,
    output logic done,
    output logic error,
    output logic [15:0] c_valid,
    output logic [511:0] c_matrix
);
    typedef enum logic [1:0] {IDLE, PRIME, STREAM, WAIT_RESULT} state_t;
    state_t state;
    logic signed [7:0] matrix_a [0:15];
    logic signed [7:0] matrix_b [0:15];
    logic [15:0] k_latched;
    logic [5:0] stream_cycle;
    logic [15:0] complete_mask;
    logic core_start;
    logic [3:0] a_valid, b_valid;
    logic [31:0] a_west, b_north;
    logic [15:0] core_c_valid;
    logic [511:0] core_c_matrix;
    integer i;
    integer k_index;

    assign busy = (state != IDLE);
    assign c_valid = core_c_valid;
    assign c_matrix = core_c_matrix;

    always_comb begin
        core_start = (state == PRIME);
        a_valid = 4'b0000;
        b_valid = 4'b0000;
        a_west = 32'b0;
        b_north = 32'b0;
        if (state == STREAM) begin
            for (integer row = 0; row < 4; row = row + 1) begin
                k_index = integer'(stream_cycle) - row;
                if ((k_index >= 0) && (k_index < integer'(k_latched))) begin
                    a_valid[row] = 1'b1;
                    a_west[row*8 +: 8] = matrix_a[row*4 + k_index];
                end
            end
            for (integer col = 0; col < 4; col = col + 1) begin
                k_index = integer'(stream_cycle) - col;
                if ((k_index >= 0) && (k_index < integer'(k_latched))) begin
                    b_valid[col] = 1'b1;
                    b_north[col*8 +: 8] = matrix_b[k_index*4 + col];
                end
            end
        end
    end

    atlas_m4_systolic4x4 u_core (
        .clk(clk), .rst_n(rst_n), .start(core_start), .k_length(k_latched),
        .a_valid(a_valid), .b_valid(b_valid),
        .a_west(a_west), .b_north(b_north),
        .c_valid(core_c_valid), .c_matrix(core_c_matrix)
    );

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state <= IDLE;
            k_latched <= 0;
            stream_cycle <= 0;
            complete_mask <= 0;
            done <= 0;
            error <= 0;
            for (i = 0; i < 16; i = i + 1) begin
                matrix_a[i] <= 0;
                matrix_b[i] <= 0;
            end
        end else begin
            done <= 0;
            if (state != IDLE)
                complete_mask <= complete_mask | core_c_valid;
            if ((state == IDLE) && load_en && !start) begin
                if (load_bank == 1'b0)
                    matrix_a[load_addr] <= load_data;
                else
                    matrix_b[load_addr] <= load_data;
            end
            case (state)
                IDLE: begin
                    if (start) begin
                        error <= 0;
                        if ((k_length == 0) || (k_length > 4)) begin
                            error <= 1;
                            done <= 1;
                        end else begin
                            k_latched <= k_length;
                            stream_cycle <= 0;
                            complete_mask <= 0;
                            state <= PRIME;
                        end
                    end
                end
                PRIME: begin
                    stream_cycle <= 0;
                    state <= STREAM;
                end
                STREAM: begin
                    if (stream_cycle == (k_latched + 5)) begin
                        state <= WAIT_RESULT;
                    end else begin
                        stream_cycle <= stream_cycle + 1'b1;
                    end
                end
                WAIT_RESULT: begin
                    if ((complete_mask | core_c_valid) == 16'hffff) begin
                        done <= 1;
                        state <= IDLE;
                    end
                end
                default: begin
                    error <= 1;
                    done <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule

`default_nettype wire
