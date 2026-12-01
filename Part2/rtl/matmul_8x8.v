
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

    input wire [31:0] a_data_0,
    input wire [31:0] a_data_1,
    input wire [31:0] b_data_0,
    input wire [31:0] b_data_1,

    output wire [9:0] a_addr_0,
    output wire [9:0] a_addr_1,
    output wire [9:0] b_addr_0,
    output wire [9:0] b_addr_1,

    output wire a_mem_access_0,
    output wire a_mem_access_1,
    output wire b_mem_access_0,
    output wire b_mem_access_1,

    output wire [9:0] c_addr_0,
    output wire [9:0] c_addr_1,
    output wire [31:0] c_data_0,
    output wire [31:0] c_data_1,
    output wire c_valid_0,
    output wire c_valid_1,
    output wire [4:0] exception_flags
);

    // =====================================================
    // Connections between the four 4x4 systolic multipliers
    // =====================================================

    // Matrix A moves left to right.
    wire [31:0] a_tl_to_tr;
    wire [31:0] a_bl_to_br;

    // Matrix B moves top to bottom.
    wire [31:0] b_tl_to_bl;
    wire [31:0] b_tr_to_br;

    // Matrix C shifts right to left.
    wire [31:0] c_tr_to_tl;
    wire [31:0] c_br_to_bl;

    // Unused data outputs.
    wire [31:0] a_tr_unused;
    wire [31:0] a_br_unused;
    wire [31:0] b_bl_unused;
    wire [31:0] b_br_unused;

    // Unused address outputs.
    wire [9:0] a_tr_unused_addr;
    wire [9:0] a_br_unused_addr;
    wire [9:0] b_bl_unused_addr;
    wire [9:0] b_br_unused_addr;
    wire [9:0] c_tr_unused_addr;
    wire [9:0] c_br_unused_addr;

    // Internal C outputs from the left-hand tiles.
    wire [31:0] c_tl_data;
    wire [31:0] c_bl_data;
    wire [9:0] c_tl_addr;
    wire [9:0] c_bl_addr;
    wire c_tl_valid;
    wire c_bl_valid;

    // Internal C outputs from the right-hand tiles.
    wire c_tr_valid;
    wire c_br_valid;

    // Completion and exception signals.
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

    // =====================================================
    // TOP LEFT: A RAM 0, B RAM 0
    // =====================================================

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
        .c_data_out(c_tl_data),

        .a_addr(a_addr_0),
        .b_addr(b_addr_0),
        .c_addr(c_tl_addr),
        .a_mem_access(a_mem_access_0),
        .b_mem_access(b_mem_access_0),
        .c_data_available(c_tl_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd0),
        .b_loc(8'd0),

        .exception_flags(flags_tl)
    );

    // =====================================================
    // TOP RIGHT: A from top-left, B RAM 1
    // =====================================================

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

        .a_data_in(a_tl_to_tr),
        .b_data_in(32'b0),

        .a_data_out(a_tr_unused),
        .b_data_out(b_tr_to_br),

        .c_data_in(32'b0),
        .c_data_out(c_tr_to_tl),

        .a_addr(a_tr_unused_addr),
        .b_addr(b_addr_1),
        .c_addr(c_tr_unused_addr),
        .a_mem_access(),
        .b_mem_access(b_mem_access_1),
        .c_data_available(c_tr_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd0),
        .b_loc(8'd1),

        .exception_flags(flags_tr)
    );

    // =====================================================
    // BOTTOM LEFT: A RAM 1, B from top-left
    // =====================================================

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

        .a_data_in(32'b0),
        .b_data_in(b_tl_to_bl),

        .a_data_out(a_bl_to_br),
        .b_data_out(b_bl_unused),

        .c_data_in(c_br_to_bl),
        .c_data_out(c_bl_data),

        .a_addr(a_addr_1),
        .b_addr(b_bl_unused_addr),
        .c_addr(c_bl_addr),
        .a_mem_access(a_mem_access_1),
        .b_mem_access(),
        .c_data_available(c_bl_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd1),
        .b_loc(8'd0),

        .exception_flags(flags_bl)
    );

    // =====================================================
    // BOTTOM RIGHT: A from bottom-left, B from top-right
    // =====================================================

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

        .a_data_in(a_bl_to_br),
        .b_data_in(b_tr_to_br),

        .a_data_out(a_br_unused),
        .b_data_out(b_br_unused),

        .c_data_in(32'b0),
        .c_data_out(c_br_to_bl),

        .a_addr(a_br_unused_addr),
        .b_addr(b_br_unused_addr),
        .c_addr(c_br_unused_addr),
        .a_mem_access(),
        .b_mem_access(),
        .c_data_available(c_br_valid),

        .validity_mask_a_rows(4'b1111),
        .validity_mask_a_cols_b_rows(4'b1111),
        .validity_mask_b_cols(4'b1111),

        .final_mat_mul_size(8'd8),
        .a_loc(8'd1),
        .b_loc(8'd1),

        .exception_flags(flags_br)
    );

    // =====================================================
    // 8x8 OUTPUT CONTROLLER
    // =====================================================
    //
    // Each 4x4 tile produces four 32-bit C words.
    //
    // First, the left tiles write their four words.
    // At the same time, the right tiles' four words
    // are saved in small output buffers.
    //
    // Then the buffered right-tile words are written
    // to addresses 4 through 7 in each C RAM bank.
    //
    // This allows the 8x8 design to use the original
    // 4x4 output controllers without modifying matmul.v.
    // =====================================================

    reg [31:0] top_right_buffer [0:3];
    reg [31:0] bottom_right_buffer [0:3];

    reg [2:0] capture_count;
    reg [2:0] output_count;
    reg output_active;

    // Capture the four output words from the right tiles.
    always @(posedge clk) begin
        if (reset || !start_mat_mul) begin
            capture_count <= 3'd0;
            output_count <= 3'd0;
            output_active <= 1'b0;

            for (integer i = 0; i < 4; i = i + 1) begin
                top_right_buffer[i] <= 32'd0;
                bottom_right_buffer[i] <= 32'd0;
            end
        end
        else begin

            // Capture right-hand tile results while the
            // original 4x4 output streams are valid.
            if (c_tr_valid && c_br_valid &&
                capture_count < 3'd4) begin

                top_right_buffer[capture_count] <= c_tr_to_tl;
                bottom_right_buffer[capture_count] <= c_br_to_bl;

                if (capture_count == 3'd3) begin
                    output_active <= 1'b1;
                    output_count <= 3'd0;
                end

                capture_count <= capture_count + 1'b1;
            end

            // Write four buffered words after capture.
            else if (output_active) begin
                if (output_count == 3'd3) begin
                    output_active <= 1'b0;
                end
                else begin
                    output_count <= output_count + 1'b1;
                end
            end
        end
    end

    // Select left-tile output first, then buffered
    // right-tile output.
    assign c_data_0 =
        c_tl_valid ? c_tl_data :
        output_active ? top_right_buffer[output_count] :
        32'd0;

    assign c_data_1 =
        c_bl_valid ? c_bl_data :
        output_active ? bottom_right_buffer[output_count] :
        32'd0;

    // Address calculation for the second four words.
    wire [9:0] right_output_offset;

    assign right_output_offset =
        (10'd4 + {7'd0, output_count}) * address_stride_c;

    assign c_addr_0 =
        c_tl_valid ? c_tl_addr :
        output_active ? address_mat_c + right_output_offset :
        address_mat_c;

    assign c_addr_1 =
        c_bl_valid ? c_bl_addr :
        output_active ? address_mat_c + right_output_offset :
        address_mat_c;

    // Assert write enable for both halves of the output.
    assign c_valid_0 = c_tl_valid | output_active;
    assign c_valid_1 = c_bl_valid | output_active;

    // =====================================================
    // COMPLETION CONTROL
    // =====================================================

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
