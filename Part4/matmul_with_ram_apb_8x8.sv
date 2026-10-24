
`timescale 1ns/1ps

`ifndef DWIDTH
`define DWIDTH 8
`endif

`ifndef AWIDTH
`define AWIDTH 10
`endif

`ifndef MAT_MUL_SIZE
`define MAT_MUL_SIZE 4
`endif

`ifndef MASK_WIDTH
`define MASK_WIDTH 4
`endif

`ifndef ADDR_STRIDE_WIDTH
`define ADDR_STRIDE_WIDTH 8
`endif

// ============================================================
// PART 4: 8x8 FP8 MATRIX MULTIPLIER WITH APB SLAVE INTERFACE
//
// APB controls:
//   start
//   address_mat_a, address_mat_b, address_mat_c
//   address_stride_a, address_stride_b, address_stride_c
//
// APB status:
//   done
//   exception_flags
//
// RAM banks:
//   A: matrix_A, matrix_A_1, matrix_A_2
//   B: matrix_B, matrix_B_1, matrix_B_2
//   C: matrix_C, matrix_C_1, matrix_C_2
//
// Banks 0 and 1 connect to the 8x8 systolic multiplier.
// Bank 2 remains externally accessible.
// ============================================================

module matrix_multiplication_apb_8x8 (

    // APB interface
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic [9:0]  PADDR,
    input  logic        PWRITE,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic [15:0] PWDATA,
    output logic [15:0] PRDATA,
    output logic        PREADY,

    // Processing element reset
    input logic pe_resetn,

    // External interface for bank 0 of A
    input  wire [`AWIDTH-1:0] bram_addr_a_ext,
    output wire [31:0] bram_rdata_a_ext,
    input  wire [31:0] bram_wdata_a_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_a_ext,

    // External interface for bank 0 of B
    input  wire [`AWIDTH-1:0] bram_addr_b_ext,
    output wire [31:0] bram_rdata_b_ext,
    input  wire [31:0] bram_wdata_b_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_b_ext,

    // External interface for bank 0 of C
    input  wire [`AWIDTH-1:0] bram_addr_c_ext,
    output wire [31:0] bram_rdata_c_ext,
    input  wire [31:0] bram_wdata_c_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_c_ext,

    // External interface for bank 1 of A
    input  wire [`AWIDTH-1:0] bram_addr_a_1_ext,
    output wire [31:0] bram_rdata_a_1_ext,
    input  wire [31:0] bram_wdata_a_1_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_a_1_ext,

    // External interface for bank 1 of B
    input  wire [`AWIDTH-1:0] bram_addr_b_1_ext,
    output wire [31:0] bram_rdata_b_1_ext,
    input  wire [31:0] bram_wdata_b_1_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_b_1_ext,

    // External interface for bank 1 of C
    input  wire [`AWIDTH-1:0] bram_addr_c_1_ext,
    output wire [31:0] bram_rdata_c_1_ext,
    input  wire [31:0] bram_wdata_c_1_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_c_1_ext,

    // External interface for bank 2 of A
    input  wire [`AWIDTH-1:0] bram_addr_a_2_ext,
    output wire [31:0] bram_rdata_a_2_ext,
    input  wire [31:0] bram_wdata_a_2_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_a_2_ext,

    // External interface for bank 2 of B
    input  wire [`AWIDTH-1:0] bram_addr_b_2_ext,
    output wire [31:0] bram_rdata_b_2_ext,
    input  wire [31:0] bram_wdata_b_2_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_b_2_ext,

    // External interface for bank 2 of C
    input  wire [`AWIDTH-1:0] bram_addr_c_2_ext,
    output wire [31:0] bram_rdata_c_2_ext,
    input  wire [31:0] bram_wdata_c_2_ext,
    input  wire [`MASK_WIDTH-1:0] bram_we_c_2_ext

);

    // ========================================================
    // APB CONTROL AND STATUS SIGNALS
    // ========================================================

    logic start;
    logic done;
    logic [4:0] exception_flags;

    logic [`AWIDTH-1:0] address_mat_a;
    logic [`AWIDTH-1:0] address_mat_b;
    logic [`AWIDTH-1:0] address_mat_c;

    logic [`ADDR_STRIDE_WIDTH-1:0] address_stride_a;
    logic [`ADDR_STRIDE_WIDTH-1:0] address_stride_b;
    logic [`ADDR_STRIDE_WIDTH-1:0] address_stride_c;

    // ========================================================
    // APB SLAVE
    // ========================================================

    apb_slave_8x8 u_apb (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PADDR(PADDR),
        .PWRITE(PWRITE),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY),

        .start(start),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .done(done),
        .flags(exception_flags)
    );

    // ========================================================
    // INTERNAL CONTROL LOGIC
    // ========================================================

    wire reset = ~PRESETn;
    wire pe_reset = ~pe_resetn;

    logic [3:0] state;
    logic start_mat_mul;
    wire done_mat_mul;

    localparam logic [3:0]
        IDLE      = 4'd0,
        LAUNCH    = 4'd1,
        WAIT_DONE = 4'd2,
        COMPLETE  = 4'd3;

    // Preserve the existing Part 3 launch/done behavior.
    // The APB start register controls this FSM.

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state <= IDLE;
            start_mat_mul <= 1'b0;
        end
        else begin
            case (state)

                IDLE: begin
                    start_mat_mul <= 1'b0;

                    if (start)
                        state <= LAUNCH;
                end

                LAUNCH: begin
                    start_mat_mul <= 1'b1;
                    state <= WAIT_DONE;
                end

                WAIT_DONE: begin
                    start_mat_mul <= 1'b1;

                     if (done_mat_mul)
                         state <= COMPLETE;
                end

                COMPLETE: begin
                    start_mat_mul <= 1'b0;

                    if (!start)
                        state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                    start_mat_mul <= 1'b0;
                end

            endcase
        end
    end

    assign done = (state == COMPLETE);

    // ========================================================
    // INTERNAL RAM CONNECTIONS
    // ========================================================

    wire [`AWIDTH-1:0] bram_addr_a;
    wire [`AWIDTH-1:0] bram_addr_a_1;

    wire [`AWIDTH-1:0] bram_addr_b;
    wire [`AWIDTH-1:0] bram_addr_b_1;

    wire [`AWIDTH-1:0] bram_addr_c;
    wire [`AWIDTH-1:0] bram_addr_c_1;

    wire [31:0] bram_rdata_a;
    wire [31:0] bram_rdata_a_1;

    wire [31:0] bram_rdata_b;
    wire [31:0] bram_rdata_b_1;

    wire [31:0] bram_wdata_c;
    wire [31:0] bram_wdata_c_1;

    wire c_data_available;
    wire c_data_available_1;

    wire [3:0] bram_we_c;
    wire [3:0] bram_we_c_1;

    assign bram_we_c =
        c_data_available ? 4'b1111 : 4'b0000;

    assign bram_we_c_1 =
        c_data_available_1 ? 4'b1111 : 4'b0000;

    // ========================================================
    // MATRIX A RAMs
    // ========================================================

    ram matrix_A (
        .addr0(bram_addr_a),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(bram_rdata_a),

        .addr1(bram_addr_a_ext),
        .d1(bram_wdata_a_ext),
        .we1(bram_we_a_ext),
        .q1(bram_rdata_a_ext),

        .clk(PCLK)
    );

    ram matrix_A_1 (
        .addr0(bram_addr_a_1),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(bram_rdata_a_1),

        .addr1(bram_addr_a_1_ext),
        .d1(bram_wdata_a_1_ext),
        .we1(bram_we_a_1_ext),
        .q1(bram_rdata_a_1_ext),

        .clk(PCLK)
    );

    ram matrix_A_2 (
        .addr0(10'b0),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(),

        .addr1(bram_addr_a_2_ext),
        .d1(bram_wdata_a_2_ext),
        .we1(bram_we_a_2_ext),
        .q1(bram_rdata_a_2_ext),

        .clk(PCLK)
    );

    // ========================================================
    // MATRIX B RAMs
    // ========================================================

    ram matrix_B (
        .addr0(bram_addr_b),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(bram_rdata_b),

        .addr1(bram_addr_b_ext),
        .d1(bram_wdata_b_ext),
        .we1(bram_we_b_ext),
        .q1(bram_rdata_b_ext),

        .clk(PCLK)
    );

    ram matrix_B_1 (
        .addr0(bram_addr_b_1),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(bram_rdata_b_1),

        .addr1(bram_addr_b_1_ext),
        .d1(bram_wdata_b_1_ext),
        .we1(bram_we_b_1_ext),
        .q1(bram_rdata_b_1_ext),

        .clk(PCLK)
    );

    ram matrix_B_2 (
        .addr0(10'b0),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(),

        .addr1(bram_addr_b_2_ext),
        .d1(bram_wdata_b_2_ext),
        .we1(bram_we_b_2_ext),
        .q1(bram_rdata_b_2_ext),

        .clk(PCLK)
    );

    // ========================================================
    // MATRIX C RAMs
    // ========================================================

    ram matrix_C (
        .addr0(bram_addr_c),
        .d0(bram_wdata_c),
        .we0(bram_we_c),
        .q0(),

        .addr1(bram_addr_c_ext),
        .d1(bram_wdata_c_ext),
        .we1(bram_we_c_ext),
        .q1(bram_rdata_c_ext),

        .clk(PCLK)
    );

    ram matrix_C_1 (
        .addr0(bram_addr_c_1),
        .d0(bram_wdata_c_1),
        .we0(bram_we_c_1),
        .q0(),

        .addr1(bram_addr_c_1_ext),
        .d1(bram_wdata_c_1_ext),
        .we1(bram_we_c_1_ext),
        .q1(bram_rdata_c_1_ext),

        .clk(PCLK)
    );

    ram matrix_C_2 (
        .addr0(10'b0),
        .d0(32'b0),
        .we0(4'b0000),
        .q0(),

        .addr1(bram_addr_c_2_ext),
        .d1(bram_wdata_c_2_ext),
        .we1(bram_we_c_2_ext),
        .q1(bram_rdata_c_2_ext),

        .clk(PCLK)
    );

    // ========================================================
    // 8x8 SYSTOLIC MATRIX MULTIPLIER
    // ========================================================

    matmul_8x8 u_matmul_8x8 (
        .clk(PCLK),
        .reset(reset),
        .pe_reset(pe_reset),

        .start_mat_mul(start_mat_mul),
        .done_mat_mul(done_mat_mul),

        .address_mat_a(address_mat_a),
        .address_mat_b(address_mat_b),
        .address_mat_c(address_mat_c),

        .address_stride_a(address_stride_a),
        .address_stride_b(address_stride_b),
        .address_stride_c(address_stride_c),

        .a_data_0(bram_rdata_a),
        .a_data_1(bram_rdata_a_1),

        .b_data_0(bram_rdata_b),
        .b_data_1(bram_rdata_b_1),

        .a_addr_0(bram_addr_a),
        .a_addr_1(bram_addr_a_1),

        .b_addr_0(bram_addr_b),
        .b_addr_1(bram_addr_b_1),

        .c_addr_0(bram_addr_c),
        .c_addr_1(bram_addr_c_1),

        .c_data_0(bram_wdata_c),
        .c_data_1(bram_wdata_c_1),

        .c_valid_0(c_data_available),
        .c_valid_1(c_data_available_1),

        .exception_flags(exception_flags)
    );

endmodule
