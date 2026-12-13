// One pipeline stage for both display paths. Keep blanking and sync aligned.
module phosphor(input pclk,input [1:0] tint,input [23:0] source,
 input [10:0] x,input [9:0] y,output reg [23:0] rgb,
 output reg [10:0] px,output reg [9:0] py);
 wire [7:0] l=(source[23:16]>>2)+(source[15:8]>>1)+(source[7:0]>>2);
 always @(posedge pclk)begin
   px<=x;py<=y;
   case(tint)
     0:rgb<=source;
     1:rgb<={l>>3,l,l>>2};
     2:rgb<={l,(l>>1)+(l>>2),8'b0};
     3:rgb<={l,l,l};
   endcase
 end
endmodule
