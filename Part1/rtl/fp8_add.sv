`timescale 1ns/1ps

module fp8_add (
    input  logic [7:0] a,
    input  logic [7:0] b,
    output logic [7:0] result,
    output logic [4:0] flags
);

    // FP8 e3m4
    // [7]   sign
    // [6:4] exponent
    // [3:0] fraction
    // Bias = 3
    //
    // Denormals are not supported.

    logic sign_a, sign_b;
    logic [2:0] exp_a, exp_b;
    logic [3:0] frac_a, frac_b;

    logic a_zero, b_zero;
    logic a_inf, b_inf;
    logic a_nan, b_nan;

    // Extended significands:
    // hidden bit + 4 fraction bits + G/R/S space
    logic [7:0] mant_a;
    logic [7:0] mant_b;

    logic [7:0] mant_large;
    logic [7:0] mant_small;
    logic [8:0] mant_result;

    logic sign_large;
    logic sign_small;
    logic sign_result;

    integer exp_large;
    integer exp_small;
    integer exp_result;
    integer shift_amount;
    integer i;

    logic sticky;
    logic guard_bit;
    logic round_bit;
    logic sticky_bit;
    logic round_up;

    always_comb begin

        // Defaults
        result = 8'h00;
        flags  = 5'b00000;

        sign_a = a[7];
        sign_b = b[7];

        exp_a  = a[6:4];
        exp_b  = b[6:4];

        frac_a = a[3:0];
        frac_b = b[3:0];

        a_zero = (exp_a == 3'b000);
        b_zero = (exp_b == 3'b000);

        a_inf = (exp_a == 3'b111) &&
                (frac_a == 4'b0000);

        b_inf = (exp_b == 3'b111) &&
                (frac_b == 4'b0000);

        a_nan = (exp_a == 3'b111) &&
                (frac_a != 4'b0000);

        b_nan = (exp_b == 3'b111) &&
                (frac_b != 4'b0000);

        // 1.FFFF G R S
        mant_a = {1'b1, frac_a, 3'b000};
        mant_b = {1'b1, frac_b, 3'b000};

        mant_large = 8'b0;
        mant_small = 8'b0;
        mant_result = 9'b0;

        sign_large = 1'b0;
        sign_small = 1'b0;
        sign_result = 1'b0;

        exp_large = 0;
        exp_small = 0;
        exp_result = 0;
        shift_amount = 0;

        sticky = 1'b0;

        guard_bit  = 1'b0;
        round_bit  = 1'b0;
        sticky_bit = 1'b0;
        round_up   = 1'b0;

        // ------------------------------------------------------
        // SPECIAL CASES
        // ------------------------------------------------------

        // Any NaN input -> NaN
        if (a_nan || b_nan) begin
            result = 8'h71;
            flags[3] = 1'b1; // invalid
        end

        // +Inf + -Inf -> NaN
        else if (a_inf && b_inf &&
                 (sign_a != sign_b)) begin

            result = 8'h71;
            flags[3] = 1'b1;
        end

        // Infinity + Infinity with same sign
        else if (a_inf) begin
            result = {sign_a, 3'b111, 4'b0000};
        end

        else if (b_inf) begin
            result = {sign_b, 3'b111, 4'b0000};
        end

        // Both zero
        else if (a_zero && b_zero) begin
            // Same-sign zeros preserve sign.
            // Opposite-sign zeros produce +0.
            result = {
                (sign_a == sign_b) ? sign_a : 1'b0,
                3'b000,
                4'b0000
            };
        end

        // A is zero
        else if (a_zero) begin
            result = b;
        end

        // B is zero
        else if (b_zero) begin
            result = a;
        end

        // ------------------------------------------------------
        // NORMAL ADDITION/SUBTRACTION
        // ------------------------------------------------------
        else begin

            // Determine operand with greater magnitude.
            if ((exp_a > exp_b) ||
                ((exp_a == exp_b) &&
                 (frac_a >= frac_b))) begin

                mant_large = mant_a;
                mant_small = mant_b;

                exp_large = exp_a;
                exp_small = exp_b;

                sign_large = sign_a;
                sign_small = sign_b;
            end
            else begin
                mant_large = mant_b;
                mant_small = mant_a;

                exp_large = exp_b;
                exp_small = exp_a;

                sign_large = sign_b;
                sign_small = sign_a;
            end

            sign_result = sign_large;
            exp_result = exp_large;

            // --------------------------------------------------
            // Align smaller operand
            // --------------------------------------------------
            shift_amount = exp_large - exp_small;

            if (shift_amount >= 8) begin
                sticky = |mant_small;
                mant_small = 8'b0;
                mant_small[0] = sticky;
            end
            else if (shift_amount > 0) begin

                sticky = 1'b0;

                // Bits discarded during right shift become sticky.
                for (i = 0; i < 8; i = i + 1) begin
                    if (i < shift_amount)
                        sticky = sticky | mant_small[i];
                end

                mant_small = mant_small >> shift_amount;

                if (sticky)
                    mant_small[0] = 1'b1;
            end

            // --------------------------------------------------
            // Add or subtract significands
            // --------------------------------------------------
            if (sign_large == sign_small) begin
                mant_result =
                    {1'b0, mant_large} +
                    {1'b0, mant_small};
            end
            else begin
                mant_result =
                    {1'b0, mant_large} -
                    {1'b0, mant_small};
            end

            // Exact cancellation
            if (mant_result == 0) begin
                result = 8'h00;
            end
            else begin

                // ----------------------------------------------
                // Normalize after addition
                // ----------------------------------------------

                // Carry out: 1.x + 1.x can produce 10.x
                if (mant_result[8]) begin

                    // Preserve discarded LSB as sticky.
                    mant_result[0] =
                        mant_result[0] |
                        mant_result[1];

                    mant_result =
                        mant_result >> 1;

                    exp_result =
                        exp_result + 1;
                end

                // ----------------------------------------------
                // Normalize after subtraction
                // ----------------------------------------------
                else begin
                    for (i = 0; i < 8; i = i + 1) begin
                        if ((mant_result[7] == 1'b0) &&
                            (mant_result != 0) &&
                            (exp_result > 0)) begin

                            mant_result =
                                mant_result << 1;

                            exp_result =
                                exp_result - 1;
                        end
                    end
                end

                // ----------------------------------------------
                // Underflow
                // ----------------------------------------------
                if (exp_result <= 0) begin
                    result =
                        {sign_result,
                         3'b000,
                         4'b0000};

                    flags[1] = 1'b1;
                end

                // ----------------------------------------------
                // Overflow
                // ----------------------------------------------
                else if (exp_result >= 7) begin
                    result =
                        {sign_result,
                         3'b111,
                         4'b0000};

                    flags[4] = 1'b1;
                end

                else begin

                    // Retained:
                    // mant_result[7:3]
                    //
                    // discarded:
                    // G = bit 2
                    // R = bit 1
                    // S = bit 0

                    guard_bit  = mant_result[2];
                    round_bit  = mant_result[1];
                    sticky_bit = mant_result[0];

                    // Round-to-nearest, ties-to-even
                    round_up =
                        guard_bit &&
                        (round_bit ||
                         sticky_bit ||
                         mant_result[3]);

                    if (round_up) begin

                        // 1.1111 rounded upward -> 10.0000
                        if (mant_result[7:3] ==
                            5'b11111) begin

                            mant_result[7:3] =
                                5'b10000;

                            exp_result =
                                exp_result + 1;
                        end
                        else begin
                            mant_result[7:3] =
                                mant_result[7:3] +
                                1'b1;
                        end

                        flags[0] = 1'b1;
                    end
                    else if (guard_bit ||
                             round_bit ||
                             sticky_bit) begin

                        flags[0] = 1'b1;
                    end

                    // Rounding may itself overflow exponent.
                    if (exp_result >= 7) begin
                        result =
                            {sign_result,
                             3'b111,
                             4'b0000};

                        flags[4] = 1'b1;
                    end
                    else begin
                        result = {
                            sign_result,
                            exp_result[2:0],
                            mant_result[6:3]
                        };
                    end
                end
            end
        end
    end

endmodule