// SDHC/SDXC SPI, mode 0. No write commands. 27 MHz clock, 337.5 kHz initial.
// Accept data only after good CRC16. An error latches until reconfiguration.
module sd_reader(input clk,miso,req,input [31:0] lba,output reg cs=1,sck=0,
 output mosi,output reg [7:0] status=0,output reg [8:0] index=0,
 output reg [7:0] data=0,output reg fill=0);
 reg [5:0] div=0;
 reg [2:0] bitno=0;
 reg [7:0] tx=255,rx;
 assign mosi=tx[7];
 reg [47:0] command;
 reg [4:0] state=0;
 reg [5:0] n=0;
 reg [15:0] timeout=0,crc=0;
 reg [11:0] tries=0;
 reg [31:0] arg;
 reg [5:0] cmd;
 reg fast=0;
 task issue(input [5:0] code,input [31:0] param32,input [7:0] check);
 begin
   cs<=1;cmd<=code;command<={2'b01,code,param32,check};
   state<=1;n<=0;timeout<=0;status<={2'b00,code};
 end
 endtask
 task fail(input [7:0] why);
 begin status<=why;state<=15;cs<=1;end
 endtask
 always @(posedge clk) begin
   fill<=0;
   if(div!=(fast ? 2 : 39)) div<=div+1;
   else begin
     div<=0;sck<=!sck;
     if(!sck) begin
       rx<={rx[6:0],miso};
       if(state==7) crc<={crc[14:0],1'b0} ^ ((crc[15]^miso) ? 16'h1021 : 0);
     end else begin
       tx<={tx[6:0],1'b1};bitno<=bitno+1;
       if(bitno==7) begin
         tx<=255;
         case(state)
           0:if(n==31) issue(0,0,8'h95);else n<=n+1;
           1:begin cs<=0;tx<=command[47:40];command<={command[39:0],8'hff};
             if(n==5) state<=2;else n<=n+1;end
           2:state<=3;
           3:if(rx[7]) begin
               timeout<=timeout+1;
               if(timeout==31) fail(8'h80|cmd);
             end else if(rx>1) fail(8'hc0|cmd);
             else case(cmd)
               0:issue(8,32'h1aa,8'h87);
               8,58:begin state<=4;n<=0;end
               55:issue(41,32'h40000000,1);
               41:if(!rx) issue(58,0,1);
                  else if(tries==4095) fail(8'he9);
                  else begin tries<=tries+1;issue(55,0,1);end
               17:begin state<=6;timeout<=0;end
             endcase
           4:begin
             arg<={arg[23:0],rx};n<=n+1;
             if(n==3) begin
               if(cmd==8) begin
                 if({arg[3:0],rx}==12'h1aa) issue(55,0,1);else fail(8'h88);
               end else if(arg[23:22]!=3) fail(8'hfa);
               else begin cs<=1;status<=8'h40;state<=5;fast<=1;end
             end
           end
           5:if(req) issue(17,lba,1);
           6:if(rx==8'hfe) begin state<=7;crc<=0;index<=0;end
             else if(rx!=255 || timeout==65535) fail(8'hf1);
             else timeout<=timeout+1;
           7:begin data<=rx;fill<=1;state<=10;end
           8:if(rx!=crc[15:8]) fail(8'hf2);else state<=9;
           9:if(rx!=crc[7:0]) fail(8'hf3);
             else begin cs<=1;status<=8'h41;state<=11;end
           11:if(!req) begin state<=5;status<=8'h40;end
         endcase
       end
     end
   end
   if(state==10) begin
     if(index==511) state<=8;
     else begin index<=index+1;state<=7;end
   end
 end
endmodule
