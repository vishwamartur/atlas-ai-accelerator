`default_nettype none

// M2: 4x4 nearest-neighbour INT8 systolic array.
// A operands move east; B operands move south. Inputs must be wavefront-skewed.
module atlas_m2_systolic4x4 (
    input  logic         clk,
    input  logic         rst_n,
    input  logic         start,
    input  logic [3:0]   a_valid,
    input  logic [3:0]   b_valid,
    input  logic [31:0]  a_west,
    input  logic [31:0]  b_north,
    output logic [15:0]  c_valid,
    output logic [511:0] c_matrix
);
    logic signed [7:0] a_pipe [0:3][0:3];
    logic signed [7:0] b_pipe [0:3][0:3];
    logic              av_pipe [0:3][0:3];
    logic              bv_pipe [0:3][0:3];
    logic signed [31:0] accum [0:3][0:3];
    logic [2:0] k_count [0:3][0:3];

    wire signed [7:0] a_here [0:3][0:3];
    wire signed [7:0] b_here [0:3][0:3];
    wire              av_here [0:3][0:3];
    wire              bv_here [0:3][0:3];

    genvar r, c;
    generate
        for (r = 0; r < 4; r = r + 1) begin : rows
            for (c = 0; c < 4; c = c + 1) begin : cols
                if (c == 0) begin : a_boundary
                    assign a_here[r][c] = $signed(a_west[r*8 +: 8]);
                    assign av_here[r][c] = a_valid[r];
                end else begin : a_link
                    assign a_here[r][c] = a_pipe[r][c-1];
                    assign av_here[r][c] = av_pipe[r][c-1];
                end
                if (r == 0) begin : b_boundary
                    assign b_here[r][c] = $signed(b_north[c*8 +: 8]);
                    assign bv_here[r][c] = b_valid[c];
                end else begin : b_link
                    assign b_here[r][c] = b_pipe[r-1][c];
                    assign bv_here[r][c] = bv_pipe[r-1][c];
                end

                wire signed [15:0] product = a_here[r][c] * b_here[r][c];
                wire signed [31:0] product_ext = {{16{product[15]}}, product};
                wire signed [31:0] next_sum = accum[r][c] + product_ext;
                localparam integer IDX = r*4 + c;

                always_ff @(posedge clk) begin
                    if (!rst_n) begin
                        a_pipe[r][c] <= '0;
                        b_pipe[r][c] <= '0;
                        av_pipe[r][c] <= 1'b0;
                        bv_pipe[r][c] <= 1'b0;
                        accum[r][c] <= '0;
                        k_count[r][c] <= '0;
                        c_valid[IDX] <= 1'b0;
                        c_matrix[IDX*32 +: 32] <= '0;
                    end else if (start) begin
                        a_pipe[r][c] <= '0;
                        b_pipe[r][c] <= '0;
                        av_pipe[r][c] <= 1'b0;
                        bv_pipe[r][c] <= 1'b0;
                        accum[r][c] <= '0;
                        k_count[r][c] <= '0;
                        c_valid[IDX] <= 1'b0;
                    end else begin
                        a_pipe[r][c] <= a_here[r][c];
                        b_pipe[r][c] <= b_here[r][c];
                        av_pipe[r][c] <= av_here[r][c];
                        bv_pipe[r][c] <= bv_here[r][c];
                        c_valid[IDX] <= 1'b0;
                        if (av_here[r][c] && bv_here[r][c]) begin
                            accum[r][c] <= next_sum;
                            if (k_count[r][c] == 3'd3) begin
                                c_matrix[IDX*32 +: 32] <= next_sum;
                                c_valid[IDX] <= 1'b1;
                                k_count[r][c] <= '0;
                            end else begin
                                k_count[r][c] <= k_count[r][c] + 3'd1;
                            end
                        end
                    end
                end
            end
        end
    endgenerate
endmodule

`default_nettype wire
