
module apb_slave_8x8 (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic [9:0]  PADDR,
    input  logic        PWRITE,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic [15:0] PWDATA,
    output logic [15:0] PRDATA,
    output logic        PREADY,

    output logic        start,
    output logic [9:0]  address_mat_a,
    output logic [9:0]  address_mat_b,
    output logic [9:0]  address_mat_c,
    output logic [7:0]  address_stride_a,
    output logic [7:0]  address_stride_b,
    output logic [7:0]  address_stride_c,

    input  logic        done,
    input  logic [4:0]  flags
);

    localparam logic [9:0]
        REG_START    = 10'h000,
        REG_ADDR_A   = 10'h002,
        REG_ADDR_B   = 10'h004,
        REG_ADDR_C   = 10'h006,
        REG_STRIDE_A = 10'h008,
        REG_STRIDE_B = 10'h00A,
        REG_STRIDE_C = 10'h00C,
        REG_DONE     = 10'h00E,
        REG_FLAGS    = 10'h010;

    assign PREADY = 1'b1;

    // Configuration registers
    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            start            <= 1'b0;
            address_mat_a    <= '0;
            address_mat_b    <= '0;
            address_mat_c    <= '0;
            address_stride_a <= '0;
            address_stride_b <= '0;
            address_stride_c <= '0;
        end
        else if (PSEL && PENABLE && PWRITE) begin
            case (PADDR)
                REG_START:    start            <= PWDATA[0];
                REG_ADDR_A:   address_mat_a    <= PWDATA[9:0];
                REG_ADDR_B:   address_mat_b    <= PWDATA[9:0];
                REG_ADDR_C:   address_mat_c    <= PWDATA[9:0];
                REG_STRIDE_A: address_stride_a <= PWDATA[7:0];
                REG_STRIDE_B: address_stride_b <= PWDATA[7:0];
                REG_STRIDE_C: address_stride_c <= PWDATA[7:0];
                default: ;
            endcase
        end
    end

    // Readback and status registers
    always_comb begin
        PRDATA = 16'h0000;

        if (PSEL && !PWRITE) begin
            case (PADDR)
                REG_START:    PRDATA = {15'b0, start};
                REG_ADDR_A:   PRDATA = {6'b0, address_mat_a};
                REG_ADDR_B:   PRDATA = {6'b0, address_mat_b};
                REG_ADDR_C:   PRDATA = {6'b0, address_mat_c};
                REG_STRIDE_A: PRDATA = {8'b0, address_stride_a};
                REG_STRIDE_B: PRDATA = {8'b0, address_stride_b};
                REG_STRIDE_C: PRDATA = {8'b0, address_stride_c};
                REG_DONE:     PRDATA = {15'b0, done};
                REG_FLAGS:    PRDATA = {11'b0, flags};
                default:      PRDATA = 16'h0000;
            endcase
        end
    end

endmodule

