`default_nettype none
module atlas_m9_control_regs #(
    parameter integer ADDR_WIDTH = 8
) (
    input  logic                  clk,
    input  logic                  rst_n,

    input  logic                  bus_req,
    input  logic                  bus_write,
    input  logic [7:0]            bus_addr,
    input  logic [31:0]           bus_wdata,
    input  logic [3:0]            bus_byte_en,
    output logic                  bus_ready,
    output logic                  bus_rsp_valid,
    output logic [31:0]           bus_rdata,

    output logic                  compute_start,
    output logic [ADDR_WIDTH-1:0] matrix_a_base,
    output logic [ADDR_WIDTH-1:0] matrix_b_base,
    output logic [ADDR_WIDTH-1:0] result_base_addr,
    output logic [15:0]           k_length,
    input  logic                  compute_busy,
    input  logic                  compute_done,
    input  logic                  compute_error
);
    localparam logic [7:0] REG_CTRL   = 8'h00;
    localparam logic [7:0] REG_STATUS = 8'h04;
    localparam logic [7:0] REG_A_BASE = 8'h08;
    localparam logic [7:0] REG_B_BASE = 8'h0c;
    localparam logic [7:0] REG_C_BASE = 8'h10;
    localparam logic [7:0] REG_K      = 8'h14;

    logic [31:0] a_base_reg, b_base_reg, c_base_reg;
    logic [31:0] k_reg;
    logic active_reg, done_sticky, error_sticky;

    function automatic [31:0] merge_bytes(
        input logic [31:0] old_value,
        input logic [31:0] new_value,
        input logic [3:0] byte_en
    );
        integer lane;
        begin
            merge_bytes = old_value;
            for (lane = 0; lane < 4; lane = lane + 1)
                if (byte_en[lane])
                    merge_bytes[lane*8 +: 8] = new_value[lane*8 +: 8];
        end
    endfunction

    assign bus_ready = bus_req && !bus_rsp_valid;
    assign matrix_a_base = a_base_reg[ADDR_WIDTH-1:0];
    assign matrix_b_base = b_base_reg[ADDR_WIDTH-1:0];
    assign result_base_addr = c_base_reg[ADDR_WIDTH-1:0];
    assign k_length = k_reg[15:0];

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            bus_rsp_valid <= 1'b0;
            bus_rdata <= 32'b0;
            compute_start <= 1'b0;
            a_base_reg <= 32'b0;
            b_base_reg <= 32'b0;
            c_base_reg <= 32'b0;
            k_reg <= 32'b0;
            active_reg <= 1'b0;
            done_sticky <= 1'b0;
            error_sticky <= 1'b0;
        end else begin
            bus_rsp_valid <= 1'b0;
            compute_start <= 1'b0;

            if (compute_done) begin
                active_reg <= 1'b0;
                done_sticky <= 1'b1;
                if (compute_error)
                    error_sticky <= 1'b1;
            end else if (active_reg && compute_error) begin
                active_reg <= 1'b0;
                error_sticky <= 1'b1;
            end

            if (bus_req && bus_ready) begin
                bus_rsp_valid <= 1'b1;
                if (bus_write) begin
                    case (bus_addr)
                        REG_CTRL: begin
                            if (bus_wdata[0] && bus_byte_en[0]) begin
                                if (active_reg || compute_busy) begin
                                    error_sticky <= 1'b1;
                                end else begin
                                    done_sticky <= 1'b0;
                                    error_sticky <= 1'b0;
                                    if (k_reg[15:0] == 0 || k_reg[31:16] != 0 ||
                                        k_reg[15:0] > 4) begin
                                        done_sticky <= 1'b1;
                                        error_sticky <= 1'b1;
                                    end else begin
                                        active_reg <= 1'b1;
                                        compute_start <= 1'b1;
                                    end
                                end
                            end
                        end
                        REG_STATUS: begin
                            if (bus_byte_en[0]) begin
                                if (bus_wdata[1]) done_sticky <= 1'b0;
                                if (bus_wdata[2]) error_sticky <= 1'b0;
                            end
                        end
                        REG_A_BASE: a_base_reg <= merge_bytes(a_base_reg, bus_wdata, bus_byte_en);
                        REG_B_BASE: b_base_reg <= merge_bytes(b_base_reg, bus_wdata, bus_byte_en);
                        REG_C_BASE: c_base_reg <= merge_bytes(c_base_reg, bus_wdata, bus_byte_en);
                        REG_K:      k_reg <= merge_bytes(k_reg, bus_wdata, bus_byte_en);
                        default: begin end
                    endcase
                end else begin
                    case (bus_addr)
                        REG_CTRL:   bus_rdata <= 32'b0;
                        REG_STATUS: bus_rdata <= {29'b0, error_sticky, done_sticky,
                                                   (active_reg || compute_busy)};
                        REG_A_BASE: bus_rdata <= a_base_reg;
                        REG_B_BASE: bus_rdata <= b_base_reg;
                        REG_C_BASE: bus_rdata <= c_base_reg;
                        REG_K:      bus_rdata <= k_reg;
                        default:    bus_rdata <= 32'b0;
                    endcase
                end
            end
        end
    end
endmodule
`default_nettype wire
