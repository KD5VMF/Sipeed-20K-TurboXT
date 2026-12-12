// Parallel TMDS symbol, least significant bit transmits first.
module tmds(input wire clk,reset,de,input wire [1:0] ctl,
 input wire [7:0] d,output reg [9:0] symbol);
 reg signed [5:0] disparity;
 integer i,n,balance;
 reg [8:0] q;
 always @* begin
   n=0;
   for(i=0;i<8;i=i+1)n=n+d[i];
   q[8]=!(n>4 || (n==4 && !d[0]));
   q[0]=d[0];
   for(i=1;i<8;i=i+1)q[i]=q[i-1]^d[i]^!q[8];
   balance=-8;
   for(i=0;i<8;i=i+1)balance=balance+2*q[i];
 end
 always @(posedge clk) begin
   if(reset || !de) begin
     disparity<=0;
     case(reset ? 2'b00 : ctl)
      0:symbol<=10'b1101010100;
      1:symbol<=10'b0010101011;
      2:symbol<=10'b0101010100;
      3:symbol<=10'b1010101011;
     endcase
   end else if(disparity==0 || balance==0) begin
     symbol<={!q[8],q[8],q[8]?q[7:0]:~q[7:0]};
     disparity<=disparity+(q[8]?balance:-balance);
   end else if((disparity>0 && balance>0)||(disparity<0 && balance<0)) begin
     symbol<={1'b1,q[8],~q[7:0]};
     disparity<=disparity-balance+(q[8]?2:0);
   end else begin
     symbol<={1'b0,q};
     disparity<=disparity+balance-(q[8]?0:2);
   end
 end
endmodule
