module SCipher(
    input   in,clk,rst,
    input   [127:0] block,
    input   [191:0]key_in,
    output reg  [127:0] encrypted,
    output finish
);
parameter IDLE=0, LOAD=1, ROUND=2, DONE=3;

reg [63:0] key [2:0];   //declare an array contain 3 sets of 64 bits register
reg [6:0] counter;
reg [63:0] L,R;
reg [1:0] state, next;

//crypt function
wire [63:0] f_out = ( {L[62:0],L[63]} & {L[55:0],L[63:56]} ) ^ {L[61:0],L[63:62]};

wire [63:0] nextL = R^f_out^key[0];

//generate keys
  wire [0:61] z3 = 62'b11011011101011000110010111100000010010001010011100110100001111; 
  wire [63:0] tmp = {key[2][2:0],key[2][63:3]}; 
  wire [6:0] countertmp = (counter<7'd62)? counter : counter-7'd62; 
  wire [63:0] next_k = key[0] ^ tmp ^ {tmp[0], tmp[63:1]} ^ 64'hfffffffffffffffc ^ {63'b0,z3[countertmp]};

always @(*) begin
    case(state)
        IDLE:   next = in? LOAD : IDLE;
        LOAD:   next = ROUND;
        ROUND:  next = (counter==7'd68)? DONE : ROUND;
        DONE:   next = in? DONE : IDLE;
    endcase
end

always @(posedge clk) begin
    if(rst) begin
        encrypted <= 0;
        counter <= 0;
        state <= IDLE;
        {key[2],key[1],key[0]} <= 192'b0;
    end
    else begin
        state <= next;
        if(state == LOAD) begin
            L <= block[127:64];
            R <= block[63:0];
            {key[2],key[1],key[0]} <= key_in;
            counter <= 0;
            encrypted <= 0;
        end
        else if(state == ROUND) begin
            counter <=counter+6'd1;
            L <= nextL;
            R <= L;
            //refresh key
            key[2] <= next_k; //push-in new key
            key[1] <= key[2];   //push key backward
            key[0] <= key[1];
            if(counter == 7'd68) encrypted <= {nextL, L};
        end
        //else if(state == DONE) encrypted <= {L,R};
    end

end


assign finish = (state == DONE);

endmodule