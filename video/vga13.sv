// CPU owns the DDR bridge unless it is idle and no new cache request arrived.
// Fetch 20 aligned bursts into the other bank during three HDMI scanlines.
module vga13(input sys,pclk,enable,input [10:0] x,input [9:0] y,
 input [7:0] d,input dacindex,dacdata,input available,idle,input [127:0] line,
 output reg grant=0,output reg busy=0,output [19:0] address,
 output reg tested=0,output reg active=0,output reg [23:0] rgb);
 reg [7:0] rows[0:1023];
 reg [17:0] palette[0:255];
 initial $readmemh("palette.hex",palette);
 reg [7:0] idx=0;
 reg [1:0] component=0;
 reg [11:0] rg;
 always @(posedge sys) begin
   if(dacindex)begin idx<=d;component<=0;end
   else if(dacdata)begin
     rg<={rg[5:0],d[5:0]};
     if(component==2)begin
       palette[idx]<={rg,d[5:0]};
       idx<=idx+1;component<=0;
     end else component<=component+1;
   end
 end
 reg [7:0] requested=0;
 reg req=0;
 reg [1:0] en=0;
 reg bank=0;
 reg [7:0] pixel;
 reg [17:0] color;
 reg [23:0] delay_rgb;
 reg visible=0,vis1=0,vis2=0;
 always @(posedge pclk)begin
   en<={en[0],enable};
   if(x==0 && y==0)begin
     active<=en[1];bank<=0;requested<=0;
   end
   if(active && x==0 && y>=57 && y<657 && y==57+requested*3)
     req<=~req;
   if(x==1649 && y==59+requested*3 && requested<200)begin
     bank<=requested[0];requested<=requested+1;
   end
   visible<=y>=60 && y<660;
   vis1<=visible;vis2<=vis1;
   pixel<=rows[{bank,x[10:2]}];
   color<=palette[pixel];
   delay_rgb<={color[17:12],color[17:16],color[11:6],color[11:10],color[5:0],color[5:4]};
   rgb<=vis2 ? delay_rgb : 0;
 end
 reg [2:0] sync=0;
 reg [7:0] meta,row;
 reg seen=0,fetch=0;
 reg [15:0] base;
 reg [8:0] pos;
 reg [127:0] data;
 reg copy=0,writebank;
 assign address={4'ha,base};
 always @(posedge sys)begin
   sync<={sync[1:0],req};meta<=requested;row<=meta;
   grant<=0;
   if(busy)begin
     if(!grant && idle)begin
       busy<=0;copy<=1;data<=line;
     end
   end else if(copy)begin
     rows[{writebank,pos}]<=data[7:0];
     data<=data>>8;pos<=pos+1;
     if(&pos[3:0])begin
       copy<=0;base<=base+16;
       if(pos==319)fetch<=0;
     end
   end else if(fetch)begin
     if(available)begin grant<=1;busy<=1;end
   end else if(sync[2]!=seen)begin
     seen<=sync[2];base<=row*320;writebank<=row[0];pos<=0;fetch<=1;
   end
 end
 reg clean=0;
 always @(posedge pclk)begin
   if(!active)begin clean<=0;tested<=0;end
   else if(y==55)clean<=1;
   else if(y>=60 && y<660 && x>=4 && x<1284 && rgb!=24'haa0000)clean<=0;
   else if(y==661 && clean)tested<=1;
 end
endmodule
