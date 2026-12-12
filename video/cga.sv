// Fixed 720p scan converter. Standard CGA text and interlaced-bank graphics.
module cga(input clk,pclk,wr,crtc,control,key_n,input [13:0] addr,
 input [7:0] value,input [10:0] x,input [9:0] y,input [5:0] frames,
 output reg [10:0] px,output reg [9:0] py,output reg [23:0] rgb);
 reg [7:0] low[0:8191],high[0:8191],font[0:2047];
 initial $readmemh("font.hex",font);
 reg [4:0] sel=0;
 reg [7:0] mode=8'h29,palette=0;
 reg [12:0] base=0,cursor=0;
 reg [5:0] shape=6;
 reg [2:0] sw=7;
 reg [19:0] count=0;
 reg [1:0] tint=0;
 always @(posedge clk) begin
   if(wr && !addr[0]) low[addr[13:1]]<=value;
   if(wr && addr[0]) high[addr[13:1]]<=value;
   if(control) begin
     if(addr[0]) palette<=value;else mode<=value;
   end
   if(crtc) begin
     if(!addr[0]) sel<=value[4:0];
     else case(sel)
       10:shape<=value[5:0];
       12:base[12:8]<=value[4:0];
       13:base[7:0]<=value;
       14:cursor[12:8]<=value[4:0];
       15:cursor[7:0]<=value;
     endcase
   end
   sw<={sw[1:0],key_n};
   if(sw[2]) count<=0;
   else if(!(&count)) begin
     count<=count+1;
     if(count==20'hffffe) tint<=tint+1;
   end
 end
 reg [49:0] meta=0,sync=0;
 reg [7:0] m=8'h29,p=0;
 reg [12:0] start=0,cur=0;
 reg [5:0] cs=6;
 reg [1:0] t=0;
 always @(posedge pclk) begin
   meta<={mode,palette,base,cursor,shape,tint};
   sync<=meta;
   if(x==0 && y==721) {m,p,start,cur,cs,t}<=sync;
 end
 wire [9:0] sy=y-60;
 wire [7:0] gy=sy/3;
 wire [12:0] offset=m[1] ? {gy[0],12'b0}+gy[7:1]*40+x[10:5] :
    m[0] ? gy[7:3]*80+x[10:4] : gy[7:3]*40+x[10:5];
 reg [12:0] pos;
 reg [10:0] x0,x1,x2;
 reg [9:0] y0,y1,y2;
 reg [2:0] row0,row1;
 reg [7:0] c,a,attr,glyph,octet;
 reg cursor1,cursor2;
 wire [2:0] col=m[0] ? x2[3:1] : x2[4:2];
 wire ink=cursor2 || (glyph[7-col] && !(m[5] && attr[7] && frames[5]));
 wire [1:0] pair=octet[6-2*x2[3:2]+:2];
 wire [2:0] cgacol=pair==1 ? (p[5]?3:2) : pair==2 ? (p[5]?5:4) : (p[5]?7:6);
 wire [3:0] graph=m[4] ? (octet[7-x2[3:1]] ? p[3:0] : 0) :
     pair==0 ? p[3:0] : {p[4],cgacol};
 wire [3:0] idx=(y2<60 || y2>=660 || !m[3]) ? 0 : m[1] ? graph :
     ink ? attr[3:0] : {!m[5] && attr[7],attr[6:4]};
 wire [7:0] r={4{idx[2],idx[3]}};
 wire [7:0] g=idx==6 ? 8'h55 : {4{idx[1],idx[3]}};
 wire [7:0] b={4{idx[0],idx[3]}};
 wire [7:0] l=(r>>2)+(g>>1)+(b>>2);
 always @(posedge pclk) begin
   x0<=x;x1<=x0;x2<=x1;px<=x2;
   y0<=y;y1<=y0;y2<=y1;py<=y2;
   pos<=start+offset;row0<=gy[2:0];row1<=row0;
   c<=low[pos];a<=high[pos];
   cursor1<=pos==cur && !cs[5] && frames[4] && row0>=cs[2:0];
   glyph<=font[{c,row1}];attr<=a;octet<=x1[4]?a:c;cursor2<=cursor1;
   case(t)
     0:rgb<={r,g,b};
     1:rgb<={l>>3,l,l>>2};
     2:rgb<={l,(l>>1)+(l>>2),8'b0};
     3:rgb<={l,l,l};
   endcase
 end
endmodule
