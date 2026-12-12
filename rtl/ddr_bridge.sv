// One outstanding byte transfer. Source payload stays stable through
// acknowledgement. Data returns before the synchronized ack toggles.
module ddr_bridge(input clk,memclk,reset,calibrated,
 input request,wr,input [19:0] address,input [7:0] wd,
 output reg [7:0] rd,output ready,
 output [26:0] addr,output [2:0] cmd,output cmd_en,input cmd_ready,
 output [127:0] data,output [15:0] mask,output we,input data_ready,
 input [127:0] response,input response_valid);
 reg req=0,ack=0;
 reg [1:0] req_sync=0; reg [2:0] ack_sync=0;
 reg [19:0] a;
 reg [7:0] value,result;
 reg write;
 assign ready=req==ack_sync[2] && !request;
 always @(posedge clk) begin
   ack_sync<={ack_sync[1:0],ack};
   if(reset) req<=0;
   else if(request && req==ack_sync[2]) begin
     req<=~req; a<=address; value<=wd; write<=wr;
   end
   if(ack_sync[1]!=ack_sync[2]) rd<=result;
 end
 reg active=0;
 reg [19:0] latched;
 reg [7:0] payload;
 reg writing;
 reg pending=0;
 assign addr={latched[13:11],8'b0,latched[19:14],latched[10:4],3'b0};
 assign cmd=writing ? 3'd0 : 3'd1;
 assign cmd_en=active && calibrated && cmd_ready && (!writing || data_ready);
 assign we=cmd_en && writing;
 assign data={16{payload}};
 assign mask=~(16'h1<<latched[3:0]);
 always @(posedge memclk) begin
   req_sync<={req_sync[0],req};
   if(!calibrated) begin ack<=0; active<=0; pending<=0; end
   else if(active) begin
     if(cmd_en) begin
       active<=0;
       if(writing) ack<=req_sync[1];
       else pending<=1;
     end
   end else if(pending) begin
     if(response_valid) begin
       result<=response[8*latched[3:0]+:8]; ack<=req_sync[1]; pending<=0;
     end
   end else if(req_sync[1]!=ack) begin
     latched<=a; payload<=value; writing<=write; active<=1;
   end
 end
endmodule
