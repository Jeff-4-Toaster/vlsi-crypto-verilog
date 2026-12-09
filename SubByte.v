module subByte(
input   [7:0]  in,
output	[7:0]  out
);

wire    [7:0]   M12,M23;

mapping_stage1 M1( .in(in), .out(M12) );
mapping_stage2 M2( .P(M12), .P_inv(M23));
mapping_stage3 M3( .in(M23), .affine(out));


endmodule


module mapping_stage1(
input   [7:0]  in,
output  [7:0]  out
);

wire x_61 = in[6]^in[1];   //b0,b1
wire x_4321= ^in[4:1];     //b2,b6
wire x_76 = ^in[7:6];      //b3,b6
wire x_21 = ^in[2:1];      //b3,b4
wire x_75 = in[7]^in[5];   //b4,b5,b7

assign out[0] = x_61^in[0];
assign out[1] = x_61^in[4];
assign out[2] = x_4321^in[7];
assign out[3] = x_76^x_21;
assign out[4] = x_75^x_21^in[3];
assign out[5] = x_75^in[3]^in[2];
assign out[6] = x_76^x_4321;
assign out[7] = x_75;


endmodule


module mapping_stage2(
input   [7:0]   P,
output  [7:0]   P_inv
);
wire    [3:0]   Ph = P[7:4];
wire    [3:0]   Pl = P[3:0];

wire    [3:0]   Pxor = Ph^Pl;
wire    [3:0]   Pmul;

GF4_mul mul1( .A(Pxor), .B(Pl), .out(Pmul) );

  wire    [3:0]   lamda;	//*lamda
assign  lamda = { (Ph[2]^Ph[1]^Ph[0]) , (Ph[3]^Ph[0]) , Ph[3] , (Ph[3]^Ph[2]) };

  wire    [3:0]   invxor = lamda ^ Pmul;	//xor before invert x
// calculate the delta which have 3 elements to xor
wire    [1:0]   D1s = {invxor[2], invxor[3]};
wire    [1:0]   D2s;
GF22_mul mul_D2s( .A(invxor[3:2]), .B(invxor[1:0]), .out(D2s) );
wire    [1:0]   D3s = {invxor[1], invxor[1]^invxor[0]};
wire    [1:0]   delta = D1s ^ D2s ^ D3s;

wire    [1:0]   invD = {delta[1], delta[1]^delta[0]};

wire    [3:0]   invX;
GF22_mul mul2( .A(invxor[3:2]), .B(invD), .out(invX[3:2]) );
GF22_mul mul3( .A(invxor[3:2]^invxor[1:0]), .B(invD), .out(invX[1:0]) );

GF4_mul mulF1( .A(Ph), .B(invX), .out(P_inv[7:4]) );
GF4_mul mulF2( .A(Pxor), .B(invX), .out(P_inv[3:0]));

endmodule


//4bits multiplier
module GF4_mul(
input   [3:0]   A,B,
output  [3:0]   out
);
wire    [1:0]   Ah = A[3:2];
wire    [1:0]   Al = A[1:0];
wire    [1:0]   Bh = B[3:2];
wire    [1:0]   Bl = B[1:0];

wire    [1:0]   Ah_Bh, A_B, Al_Bl;

GF22_mul mul1( .A(Ah), .B(Bh), .out(Ah_Bh) );
GF22_mul mul2( .A(Ah^Al), .B(Bh^Bl), .out(A_B) );
GF22_mul mul3( .A(Al), .B(Bl), .out(Al_Bl) );

  wire    [1:0]   phi;	//*phi
assign  phi[1] = Ah_Bh[1] ^ Ah_Bh[0];
assign  phi[0] = Ah_Bh[1];

assign  out = { (A_B^Al_Bl) , (phi^Al_Bl) };

endmodule


//2bits multiplier
module GF22_mul(
input   [1:0]   A,B,
output  [1:0]   out
);
assign  out[1] = (A[1]&B[1]) ^ (A[1]&B[0]) ^ (A[0]&B[1]);
assign  out[0] = (A[1]&B[1]) ^ (A[0]&B[0]);

endmodule


module mapping_stage3(
input   [7:0]   in,
output  [7:0]   affine
);
wire x_54 = in[5]^in[4];    //b0,b1
wire x_62 = in[6]^in[2];    //b0,b6
wire x_4321 = ^in[4:1];     //b2,b3
wire x_651= in[6]^in[5]^in[1]; //b4,b5,b7

wire    [7:0]   out;

assign out[0] = x_54^x_62^in[0];
assign out[1] = x_54;
assign out[2] = x_4321^in[7];
assign out[3] = x_4321^in[5];
assign out[4] = x_651^in[4]^in[2];
assign out[5] = x_651;
assign out[6] = x_62;
assign out[7] = x_651^in[7];

//affine = ......

assign affine[0]    =   ~(out[0]^out[4]^out[5]^out[6]^out[7]);
assign affine[1]    =   ~(out[1]^out[5]^out[6]^out[7]^out[0]);
assign affine[2]    =   out[2]^out[6]^out[7]^out[0]^out[1];
assign affine[3]    =   out[3]^out[7]^out[0]^out[1]^out[2];
assign affine[4]    =   out[4]^out[0]^out[1]^out[2]^out[3];
assign affine[5]    =   ~(out[5]^out[1]^out[2]^out[3]^out[4]);
assign affine[6]    =   ~(out[6]^out[2]^out[3]^out[4]^out[5]);
assign affine[7]    =   out[7]^out[3]^out[4]^out[5]^out[6];

endmodule
