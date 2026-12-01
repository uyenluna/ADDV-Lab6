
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

module matmul_apb_external_mem (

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

    // External memory interfaces (two banks per matrix)
    output wire [9:0] bram_addr_a,
    input wire [31:0] bram_rdata_a,
    output wire a_mem_access_0,
    output wire [9:0] bram_addr_a_1,
    input wire [31:0] bram_rdata_a_1,
    output wire a_mem_access_1,
    output wire [9:0] bram_addr_b,
    input wire [31:0] bram_rdata_b,
    output wire b_mem_access_0,
    output wire [9:0] bram_addr_b_1,
    input wire [31:0] bram_rdata_b_1,
    output wire b_mem_access_1,
    output wire [9:0] bram_addr_c,
    output wire [31:0] bram_wdata_c,
    output wire c_data_available,
    output wire [9:0] bram_addr_c_1,
    output wire [31:0] bram_wdata_c_1,
    output wire c_data_available_1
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

        .a_mem_access_0(a_mem_access_0),
        .a_mem_access_1(a_mem_access_1),
        .b_mem_access_0(b_mem_access_0),
        .b_mem_access_1(b_mem_access_1),
        .exception_flags(exception_flags)
    );

endmodule
