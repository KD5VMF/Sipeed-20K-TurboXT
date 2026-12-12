// 512 direct-mapped 16-byte lines with 7-bit tag + valid.
// Single master. Write through to DDR, invalidate the indexed line on writes.
module cache(input clk,reset,request,wr,input [19:0] address,input [7:0] wd,
 output reg [7:0] rd,output ready,output reg launch,output reg store,
 output reg [19:0] target,output reg [7:0] value,input [127:0] line,input idle);
 reg [135:0] mem[0:511];
 reg [135:0] hitdata;
 reg [2:0] state=0;
 reg [8:0] clear=0;
 assign ready=state==1 && !request;
 always @(posedge clk) begin
   launch<=0;
   hitdata<=mem[address[12:4]];
   if(reset) begin state<=0;clear<=0;end
   else case(state)
     0:begin
       mem[clear]<=0;
       clear<=clear+1;
       if(&clear) state<=1;
     end
     1:if(request) begin
       target<=address;value<=wd;store<=wr;
       if(wr) begin
         mem[address[12:4]]<=0;
         launch<=1;state<=3;
       end else state<=2;
     end
     2:if(hitdata[135:128]=={1'b1,target[19:13]}) begin
       rd<=hitdata[8*target[3:0]+:8];state<=1;
     end else begin launch<=1;state<=3;end
     3:if(!launch && idle) begin
       if(!store) begin
         mem[target[12:4]]<={1'b1,target[19:13],line};
         rd<=line[8*target[3:0]+:8];
       end
       state<=1;
     end
   endcase
 end
endmodule
