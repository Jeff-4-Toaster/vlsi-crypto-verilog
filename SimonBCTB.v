`timescale 1ns/1ns
module simonTB;
    reg in,rst,clk;
  reg [127:0] block;
  reg [191:0] key_in;
  wire [127:0] ciphertext;
    wire finish;
    
    SCipher uut(.in(in), .rst(rst), .clk(clk), .block(block), .key_in(key_in), .encrypted(ciphertext), .finish(finish) );
    

    initial clk=0;
    always #5 clk=~clk;
    
    initial begin
        in=0;rst=1;
        //test block and key_in are from official spec
        block = 128'h206572656874206e6568772065626972;
        key_in = 192'h17161514131211100f0e0d0c0b0a09080706050403020100;
        #15  rst=0; in=1;
        #50 in=0;
        #1000
        $finish;    //expecting "c4ac61effcdc0d4f 6c9c8d6e2597b85b"
    end


    initial begin
      	$dumpfile("simonwf.vcd");
        $dumpvars(0,simonTB);
    end


endmodule