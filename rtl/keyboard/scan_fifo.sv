// Set 1 byte queue, same clock domain as the I/O bridge.
module scan_fifo(input wire clk,reset,input wire push,input wire [7:0] value,
 output wire full,output wire [7:0] scan,output wire valid,input wire ready);
 reg [7:0] bytes[0:63];
 reg [6:0] r,w;
 assign full=(w-r)==7'd64;
 assign valid=w!=r;
 assign scan=bytes[r[5:0]];
 always @(posedge clk) begin
   if(reset) begin r<=0;w<=0;end
   else begin
     if(valid && ready) r<=r+1'b1;
     if(push && !full) begin bytes[w[5:0]]<=value;w<=w+1'b1;end
   end
 end
endmodule
