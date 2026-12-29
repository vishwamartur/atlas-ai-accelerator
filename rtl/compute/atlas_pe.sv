`default_nettype none

module atlas_pe (
    input  logic                    clk,
    input  logic                    rst_n,
    input  logic                    valid_in,
    input  logic signed [7:0]       a,
    input  logic signed [7:0]       b,
    input  logic signed [31:0]      acc_in,
    output logic                    valid_out,
    output logic signed [31:0]      result
);

    logic signed [15:0] product;
    logic signed [31:0] product_ext;

    always_comb begin
        product     = a * b;
        product_ext = {{16{product[15]}}, product};
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            valid_out <= 1'b0;
            result    <= '0;
        end else begin
            valid_out <= valid_in;
            if (valid_in) begin
                result <= acc_in + product_ext;
            end
        end
    end

endmodule

`default_nettype wire
