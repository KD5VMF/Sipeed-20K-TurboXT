// CPU owns the DDR bridge unless it is idle and no new cache request arrived.
// Fetch 20 aligned bursts into the other bank during three HDMI scanlines.
module vga13(input sys,pclk,input [2:0] vm,input [15:0] origin,input [7:0] pitch,input [95:0] colors,input [3:0] enabled,input [10:0] x,input [9:0] y,
 input [7:0] d,input dacindex,dacdata,input available,idle,input [127:0] line,
 output reg grant=0,output reg busy=0,output [19:0] address,
 output reg tested=0,output reg active=0,output reg [23:0] rgb);
 reg [31:0] rows[0:255];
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
 reg [8:0] requested=0;
 reg req=0,bank=0;
 reg [2:0] v1,v2,mode=0;
 reg [99:0] cm,cp;
 reg [31:0] word_q;
 reg [4:0] sub;
 reg [17:0] color;
 reg [3:0] ink;
 reg [23:0] delay_rgb;
 reg visible=0,vis1=0,vis2=0;
 wire tall=mode==7;
 wire narrow=mode==3;
 wire [2:0] bitno=~(narrow ? sub[4:2] : sub[3:1]);
 wire [5:0] c=cp[6*ink+:6];
 wire [9:0] top_y=tall ? 10 : 60;
 wire [9:0] step_y=tall ? 2 : 3;
 reg [9:0] next_y=60;
 always @(posedge pclk)begin
   v1<=vm;v2<=v1;cm<={enabled,colors};cp<=cm;
   if(x==0 && y==0)begin
     active<=v2[0];mode<=v2;bank<=0;requested<=0;next_y<=v2==7 ? 10 : 60;
   end
   if(active && x==0 && y==next_y-step_y && requested<(tall ? 350 : 200))req<=~req;
   if(x==1649 && y==next_y-1 && requested<(tall ? 350 : 200))begin
     bank<=requested[0];requested<=requested+1;next_y<=next_y+step_y;
   end
   visible<=y>=top_y && y<(tall ? 710 : 660);
   vis1<=visible;vis2<=vis1;
   word_q<=rows[{bank,narrow ? {1'b0,x[10:5]} : x[10:4]}];
   sub<=x[4:0];
   ink<={word_q[24+bitno],word_q[16+bitno],word_q[8+bitno],word_q[bitno]} & cp[99:96];
   color<=palette[word_q[8*sub[3:2]+:8]];
   delay_rgb<= mode==1 ? {color[17:12],color[17:16],color[11:6],color[11:10],color[5:0],color[5:4]} :
               {{4{c[2],c[5]}},{4{c[1],c[4]}},{4{c[0],c[3]}}};
   rgb<=vis2 ? delay_rgb : 0;
 end
 reg [2:0] sync=0;
 reg [8:0] meta,row;
 reg seen=0,fetch=0;
 reg [17:0] base;
 reg [6:0] pos;
 reg [1:0] beat;
 reg [127:0] data;
 reg copy=0,writebank;
 reg [15:0] rowbase;
 reg [2:0] ms,ms2;
 reg planar_fetch;
 assign address=planar_fetch ? {2'b11,base} : {4'ha,base[15:0]};
 always @(posedge sys)begin
   ms<=mode;ms2<=ms;
   sync<={sync[1:0],req};meta<=requested;row<=meta;
   grant<=0;
   if(busy)begin
     if(!grant && idle)begin
       busy<=0;copy<=1;data<=line;
     end
   end else if(copy)begin
     rows[{writebank,pos}]<=data[31:0];
     data<=data>>32;pos<=pos+1;
     beat<=beat+1;
     if(&beat || pos==(ms2==3 ? 39 : 79))begin
       copy<=0;base<=base+16;
       if(pos==(ms2==3 ? 39 : 79))fetch<=0;
     end
   end else if(fetch)begin
     if(available)begin grant<=1;busy<=1;end
   end else if(sync[2]!=seen)begin
     seen<=sync[2];writebank<=row[0];beat<=0;pos<=ms2==1 ? 0 : 7'd0-(row==0 ? origin[1:0] : rowbase[1:0]);fetch<=1;
     planar_fetch<=ms2!=1;
     base<=ms2==1 ? row*320 : {row==0 ? origin : rowbase,2'b00};
     rowbase<=(row==0 ? origin : rowbase)+{pitch,1'b0};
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
