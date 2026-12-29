`default_nettype none

// M1: 4x4 INT8 outer-product accumulation tile.
// Four accepted beats (K=0..3) produce sixteen signed INT32 dot products.
// start must accompany the first valid beat of each tile.
module atlas_m1_tile (
    input  logic         clk,
    input  logic         rst_n,
    input  logic         start,
    input  logic         valid_in,
    input  logic [31:0]  a_rows,
    input  logic [31:0]  b_cols,
    output logic         valid_out,
    output logic [511:0] c_matrix
);
    logic [1:0] k_count;
    logic signed [31:0] accum [0:15];
    wire signed [7:0] a_value [0:3];
    wire signed [7:0] b_value [0:3];

    genvar r, c;
    generate
        for (r = 0; r < 4; r = r + 1) begin : unpack_a
            assign a_value[r] = $signed(a_rows[r*8 +: 8]);
        end
        for (c = 0; c < 4; c = c + 1) begin : unpack_b
            assign b_value[c] = $signed(b_cols[c*8 +: 8]);
        end
        for (r = 0; r < 4; r = r + 1) begin : row_cells
            for (c = 0; c < 4; c = c + 1) begin : col_cells
                localparam integer IDX = r*4 + c;
                wire signed [15:0] product = a_value[r] * b_value[c];
                wire signed [31:0] product_ext = {{16{product[15]}}, product};
                wire signed [31:0] next_sum =
                    (start ? 32'sd0 : accum[IDX]) + product_ext;

                always_ff @(posedge clk) begin
                    if (!rst_n) begin
                        accum[IDX] <= '0;
                        c_matrix[IDX*32 +: 32] <= '0;
                    end else if (valid_in) begin
                        accum[IDX] <= next_sum;
                        if (k_count == 2'd3)
                            c_matrix[IDX*32 +: 32] <= next_sum;
                    end
                end
            end
        end
    endgenerate

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            k_count   <= 2'd0;
            valid_out <= 1'b0;
        end else begin
            valid_out <= 1'b0;
            if (valid_in) begin
                if (start)
                    k_count <= 2'd1;
                else
                    k_count <= k_count + 2'd1;
                if (k_count == 2'd3)
                    valid_out <= 1'b1;
            end
        end
    end
endmodule

`default_nettype wire
