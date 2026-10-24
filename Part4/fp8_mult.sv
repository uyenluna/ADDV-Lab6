`timescale 1ns/1ps

module fp8_mult (
    input  logic [7:0] a,
    input  logic [7:0] b,
    output logic [7:0] result,
    output logic [4:0] flags
);

    // FP8 e3m4:
    // [7]   = sign
    // [6:4] = exponent
    // [3:0] = fraction
    // exponent bias = 3

    logic sign_a, sign_b, sign_result;
    logic [2:0] exp_a, exp_b;
    logic [3:0] frac_a, frac_b;

    logic a_zero, b_zero;
    logic a_inf,  b_inf;
    logic a_nan,  b_nan;

    logic [4:0] mant_a, mant_b;
    logic [9:0] mant_product;

    integer exp_unbiased;
    integer exp_result;

    logic [4:0] mant_norm;
    logic guard_bit;
    logic sticky_bit;
    logic round_up;

    always_comb begin

        // Default outputs
        result = 8'h00;
        flags  = 5'b00000;

        // ---------------------------------------------------------
        // Decode operands
        // ---------------------------------------------------------
        sign_a = a[7];
        sign_b = b[7];

        exp_a  = a[6:4];
        exp_b  = b[6:4];

        frac_a = a[3:0];
        frac_b = b[3:0];

        sign_result = sign_a ^ sign_b;

        // Denormals are not required by the lab, so exponent 000
        // is treated as zero.
        a_zero = (exp_a == 3'b000);
        b_zero = (exp_b == 3'b000);

        a_inf = (exp_a == 3'b111) && (frac_a == 4'b0000);
        b_inf = (exp_b == 3'b111) && (frac_b == 4'b0000);

        a_nan = (exp_a == 3'b111) && (frac_a != 4'b0000);
        b_nan = (exp_b == 3'b111) && (frac_b != 4'b0000);

        // Hidden leading 1 for normalized operands
        mant_a = {1'b1, frac_a};
        mant_b = {1'b1, frac_b};

        mant_product = mant_a * mant_b;

        mant_norm  = 5'b00000;
        guard_bit = 1'b0;
        sticky_bit = 1'b0;
        round_up = 1'b0;

        exp_unbiased = 0;
        exp_result = 0;

        // ---------------------------------------------------------
        // Special cases
        // ---------------------------------------------------------

        // NaN input, or infinity * zero -> NaN
        if (a_nan || b_nan ||
            ((a_inf || b_inf) && (a_zero || b_zero))) begin

            // Canonical quiet NaN representation for this design
            result = 8'b0_111_0001;

            // flags[4] used here as a general exception indicator
            flags[4] = 1'b1;
        end

        // Infinity times a finite nonzero value -> infinity
        else if (a_inf || b_inf) begin
            result = {sign_result, 3'b111, 4'b0000};
            flags[4] = 1'b1;
        end

        // Zero times anything finite -> signed zero
        else if (a_zero || b_zero) begin
            result = {sign_result, 3'b000, 4'b0000};
        end

        // ---------------------------------------------------------
        // Normal multiplication
        // ---------------------------------------------------------
        else begin

            // Remove the bias from both input exponents.
            exp_unbiased =
                $signed({1'b0, exp_a}) +
                $signed({1'b0, exp_b}) -
                6;

            /*
             * Each significand is:
             *
             *   1.xxxx
             *
             * represented internally as a 5-bit integer.
             *
             * Their 10-bit product is in the range [1,4).
             *
             * If bit 9 is 1:
             *     product >= 2, so normalize using bits [9:5]
             *     and increase exponent by one.
             *
             * Otherwise:
             *     product is already in [1,2), use bits [8:4].
             */
            if (mant_product[9]) begin
                mant_norm = mant_product[9:5];

                guard_bit  = mant_product[4];
                sticky_bit = |mant_product[3:0];

                exp_result = exp_unbiased + 1;
            end
            else begin
                mant_norm = mant_product[8:4];

                guard_bit  = mant_product[3];
                sticky_bit = |mant_product[2:0];

                exp_result = exp_unbiased;
            end

            /*
             * Round-to-nearest, ties-to-even:
             *
             * Round upward when:
             *   guard = 1 AND
             *   (discarded lower bits are nonzero OR retained LSB = 1)
             */
            round_up =
                guard_bit &&
                (sticky_bit || mant_norm[0]);

            if (round_up) begin
                /*
                 * 1.1111 + one ULP can become 10.0000.
                 * Detect that case separately.
                 */
                if (mant_norm == 5'b11111) begin
                    mant_norm = 5'b10000;
                    exp_result = exp_result + 1;
                end
                else begin
                    mant_norm = mant_norm + 1'b1;
                end
            end

            // Reapply exponent bias.
            exp_result = exp_result + 3;

            // Overflow -> infinity
            if (exp_result >= 7) begin
                result = {sign_result, 3'b111, 4'b0000};
                flags[4] = 1'b1;
            end

            // Underflow/denormal result -> zero
            // Denormal support is not required.
            else if (exp_result <= 0) begin
                result = {sign_result, 3'b000, 4'b0000};
            end

            // Normal FP8 result
            else begin
                result = {
                    sign_result,
                    exp_result[2:0],
                    mant_norm[3:0]
                };
            end
        end
    end

endmodule