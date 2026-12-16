`timescale 1ns/1ns

module tb;
    reg  [7:0] in;
    wire [7:0] out;
    reg  [7:0] expected;
    integer i, pass, fail;

    subByte dut (.in(in), .out(out));

    // GF(2^8) multiply, AES polynomial x^8 + x^4 + x^3 + x + 1
    function [7:0] gmul(input [7:0] a, input [7:0] b);
        integer k;
        reg [7:0] aa;
        begin
            gmul = 8'h00;
            aa = a;
            for (k = 0; k < 8; k = k + 1) begin
                if (b[k]) gmul = gmul ^ aa;
                aa = {aa[6:0], 1'b0} ^ (aa[7] ? 8'h1b : 8'h00);
            end
        end
    endfunction

    // Reference S-Box from the FIPS 197 definition (inverse + affine)
    function [7:0] ref_sbox(input [7:0] x);
        integer k;
        reg [7:0] inv;
        begin
            inv = 8'h00;                       // inverse of 0 is defined as 0
            for (k = 1; k < 256; k = k + 1)
                if (gmul(x, k[7:0]) == 8'h01) inv = k[7:0];
            ref_sbox = inv
                     ^ {inv[6:0], inv[7]}      // rotate left 1
                     ^ {inv[5:0], inv[7:6]}    // rotate left 2
                     ^ {inv[4:0], inv[7:5]}    // rotate left 3
                     ^ {inv[3:0], inv[7:4]}    // rotate left 4
                     ^ 8'h63;
        end
    endfunction

    initial begin
        $dumpfile("sBox.vcd");
        $dumpvars(0, tb);
        pass = 0;
        fail = 0;

        for (i = 0; i < 256; i = i + 1) begin
            in = i[7:0];
            expected = ref_sbox(i[7:0]);
            #10;
            if (out === expected)              // !== also catches x / z
                pass = pass + 1;
            else begin
                fail = fail + 1;
                $display("FAIL in=%h out=%h expected=%h", in, out, expected);
            end
        end

        $display("PASS %0d/256, FAIL %0d", pass, fail);
        $finish;
    end
endmodule
