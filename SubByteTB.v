`timescale 1ns/1ns

module tb;
  reg   [7:0] in;
  wire  [7:0] out;
  
  subByte uut( .in(in), .out(out) );
  
  initial begin
    in = 8'h53; // ed
    #15
    in = 8'ha4; // 49
    #15
    in = 8'h01; // 7c
    #15
    in = 8'hff; // 16
    #15
    in = 8'h00; // 63 
    #15
    in = 8'h12; // c9
    #15
    in = 8'h3c; // eb
    #15
    in = 8'h77; // f5 
    #15
    in = 8'h9a; // b8
    #15
    in = 8'hc0; // ba 
    #15
    in = 8'he1; // f8
    
    #50
    $finish;
  end
  
  initial begin
    $dumpfile("sBox.vcd");
    $dumpvars(0,tb);
  end
  
endmodule