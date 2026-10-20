
`timescale 1ns/1ps

module matmul_8x8 (
    input wire clk,
    input wire reset,
    input wire pe_reset,
    input wire start_mat_mul,

    output wire done_mat_mul,

    input wire [9:0] address_mat_a,
    input wire [9:0] address_mat_b,
    input wire [9:0] address_mat_c,

    input wire [7:0] address_stride_a,
    input wire [7:0] address_stride_b,
    input wire [7:0] address_stride_c,

    // Two 32-bit data lanes for each input matrix
    input wire [31:0] a_data_0,
    input wire [31:0] a_data_1,
    input wire [31:0] b_data_0,
    input wire [31:0] b_data_1,

    // RAM read addresses
    output wire [9:0] a_addr_0,
    output wire [9:0] a_addr_1,
    output wire [9:0] b_addr_0,
    output wire [9:0] b_addr_1,

    // Output matrix RAM connections
    output wire [9:0] c_addr_0,
    output wire [9:0] c_addr_1,
    output wire [31:0] c_data_0,
    output wire [31:0] c_data_1,
    output wire c_valid_0,
    output wire c_valid_1,

    output wire [4:0] exception_flags
);

    // ==========================================
    // Systolic neighbor connections
    // ==========================================

    wire [31:0] a_tl_to_tr;
    wire [31:0] a_bl_to_br;
    wire [31:0] b_tl_to_bl;
    wire [31:0] b_tr_to_br;

    // C data shifting from right to left
    wire [31:0] c_tr_to_tl;
    wire [31:0] c_br_to_bl;

    // Unused boundary outputs
    wire [31:0] a_tr_unused;
    wire [31:0] a_br_unused;
    wire [31:0] b_bl_unused;
    wire [31:0] b_br_unused;

    // Unused RAM address outputs
    wire [9:0] a_tr_unused_addr;
    wire [9:0] a_br_unused_addr;
    wire [9:0] b_bl_unused_addr;
    wire [9:0] b_br_unused_addr;

    // Unused C output information
    wire [9:0] c_tr_unused_addr;
    wire [9:0] c_br_unused_addr;
    wire c_tr_unused_valid;
    wire c_br_unused_valid;

    // Exception flags
    wire [4:0] flags_tl;
    wire [4:0] flags_tr;
    wire [4:0] flags_bl;
    wire [4:0] flags_br;

    wire done_tl;
    wire done_tr;
    wire done_bl;
    wire done_br;

    assign exception_flags =
        flags_tl | flags_tr | flags_bl | flags_br;

    // ==========================================
    // Top-left block
    // ==========================================

    matmul_4x4_systolic u_top_left (
        .clk(clk),
        .reset(reset),
        .pe_reset(pe_reset),
        .start_mat_mul(start_mat_mul),
        .done_mat_mul(done_tl),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .a_data(a_data_0),
        .b_data(b_data_0),

        .a_data_in(32'b0),
        .b_data_in(32'b0),

        .a_data_out(a_tl_to_tr),
        .b_data_out(b_tl_to_bl),

        .c_data_in(c_tr_to_tl),
        .c_data_out(c_data_0),

        .a_addr(a_addr_0),
        .b_addr(b_addr_0),
        .c_addr(c_addr_0),
        .c_data_available(c_valid_0),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd0),
        .b_loc(8'd0),

        .exception_flags(flags_tl)
    );

    // ==========================================
    // Top-right block
    // ==========================================

    matmul_4x4_systolic u_top_right (
        .clk(clk),
        .reset(reset),
        .pe_reset(pe_reset),
        .start_mat_mul(start_mat_mul),
        .done_mat_mul(done_tr),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .a_data(a_data_0),
        .b_data(b_data_1),

        .a_data_in(32'b0),
        .b_data_in(a_tl_to_tr),

        .a_data_out(a_tr_unused),
        .b_data_out(b_tr_to_br),

        .c_data_in(32'b0),
        .c_data_out(c_tr_to_tl),

        .a_addr(a_tr_unused_addr),
        .b_addr(b_addr_1),
        .c_addr(c_tr_unused_addr),
        .c_data_available(c_tr_unused_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd1),
        .b_loc(8'd0),

        .exception_flags(flags_tr)
    );

    // ==========================================
    // Bottom-left block
    // ==========================================

    matmul_4x4_systolic u_bottom_left (
        .clk(clk),
        .reset(reset),
        .pe_reset(pe_reset),
        .start_mat_mul(start_mat_mul),
        .done_mat_mul(done_bl),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .a_data(a_data_1),
        .b_data(b_data_0),

        .a_data_in(b_tl_to_bl),
        .b_data_in(32'b0),

        .a_data_out(a_bl_to_br),
        .b_data_out(b_bl_unused),

        .c_data_in(c_br_to_bl),
        .c_data_out(c_data_1),

        .a_addr(a_addr_1),
        .b_addr(b_bl_unused_addr),
        .c_addr(c_addr_1),
        .c_data_available(c_valid_1),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd0),
        .b_loc(8'd1),

        .exception_flags(flags_bl)
    );

    // ==========================================
    // Bottom-right block
    // ==========================================

    matmul_4x4_systolic u_bottom_right (
        .clk(clk),
        .reset(reset),
        .pe_reset(pe_reset),
        .start_mat_mul(start_mat_mul),
        .done_mat_mul(done_br),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .a_data(a_data_1),
        .b_data(b_data_1),

        .a_data_in(b_tr_to_br),
        .b_data_in(a_bl_to_br),

        .a_data_out(a_br_unused),
        .b_data_out(b_br_unused),

        .c_data_in(32'b0),
        .c_data_out(c_br_to_bl),

        .a_addr(a_br_unused_addr),
        .b_addr(b_br_unused_addr),
        .c_addr(c_br_unused_addr),
        .c_data_available(c_br_unused_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd1),
        .b_loc(8'd1),

        .exception_flags(flags_br)
    );

    // ==========================================
    // Completion control
    // ==========================================

    // 8x8 computation and output shifting
    // require more cycles than the original 4x4.

    reg [7:0] cycle_count;
    reg done_reg;

    always @(posedge clk) begin
        if (reset || !start_mat_mul) begin
            cycle_count <= 8'd0;
            done_reg <= 1'b0;
        end
        else if (!done_reg) begin
            if (cycle_count == 8'd35)
                done_reg <= 1'b1;
            else
                cycle_count <= cycle_count + 1'b1;
        end
    end

    assign done_mat_mul = done_reg;

endmodule
