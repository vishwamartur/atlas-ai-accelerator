`default_nettype none

// M3 wrapper: accepts ordinary row-major 4x4 matrices and generates
// the canonical wavefront skew required by the M2 systolic array.
module atlas_m3_matmul4x4 (
    input  logic         clk,
    input  logic         rst_n,
    input  logic         start,
    input  logic [127:0] a_matrix,
    input  logic [127:0] b_matrix,
    output logic         busy,
    output logic         done,
    output logic [15:0]  c_valid,
    output logic [511:0] c_matrix
);
    logic [127:0] a_latched, b_latched;
    logic [3:0] cycle_count;
    logic active;
    logic [3:0] a_valid, b_valid;
    logic [31:0] a_west, b_north;

    integer i, k;
    always_comb begin
        a_valid = 4'b0000;
        b_valid = 4'b0000;
        a_west = 32'b0;
        b_north = 32'b0;
        if (active) begin
            for (i = 0; i < 4; i = i + 1) begin
                if ((cycle_count >= i) && (cycle_count < i + 4)) begin
                    k = cycle_count - i;
                    a_valid[i] = 1'b1;
                    a_west[i*8 +: 8] = a_latched[(i*4+k)*8 +: 8];
                end
                if ((cycle_count >= i) && (cycle_count < i + 4)) begin
                    k = cycle_count - i;
                    b_valid[i] = 1'b1;
                    b_north[i*8 +: 8] = b_latched[(k*4+i)*8 +: 8];
                end
            end
        end
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            a_latched <= '0;
            b_latched <= '0;
            cycle_count <= '0;
            active <= 1'b0;
            busy <= 1'b0;
            done <= 1'b0;
        end else begin
            done <= 1'b0;
            if (start && !busy) begin
                a_latched <= a_matrix;
                b_latched <= b_matrix;
                cycle_count <= 4'd0;
                active <= 1'b1;
                busy <= 1'b1;
            end else begin
                if (active) begin
                    if (cycle_count == 4'd6)
                        active <= 1'b0;
                    else
                        cycle_count <= cycle_count + 4'd1;
                end
                if (c_valid[15]) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end
            end
        end
    end

    atlas_m2_systolic4x4 u_systolic (
        .clk(clk),
        .rst_n(rst_n),
        .start(start && !busy),
        .a_valid(a_valid),
        .b_valid(b_valid),
        .a_west(a_west),
        .b_north(b_north),
        .c_valid(c_valid),
        .c_matrix(c_matrix)
    );
endmodule

`default_nettype wire
