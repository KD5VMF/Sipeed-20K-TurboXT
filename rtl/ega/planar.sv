// CPU-facing plane controller. A read loads all four latches together.
module planar(input clk,reset,wr,rd,input [15:0] port,input [7:0] d,
 input [31:0] latch, output reg [2:0] mode=0,
 output reg [3:0] planes,output [31:0] result, output [7:0] memread,
 output reg [7:0] iodata,output reg [15:0] start,output reg [7:0] pitch,
 output reg [95:0] colors,output reg [3:0] enabled);
 reg [3:0] gi,si;
 reg [4:0] ai,ci;
 reg phase;
 reg [7:0] gc[0:8];
 integer i;
 function automatic [5:0] standard(input [3:0] n);
 standard=n==6 ? 6'h14 : {{3{n[3]}},n[2:0]};
 endfunction
 always @(posedge clk)begin
   if(reset || (wr && port==16'h3c3))begin
     mode<=reset ? 0 : d[2:0];
     start<=0;pitch<=d==3 ? 20 : 40;
     planes<=15;enabled<=15;phase<=0;
     for(i=0;i<9;i=i+1)gc[i]<=i==8 ? 255 : i==7 ? 15 : i==6 ? 5 : 0;
     for(i=0;i<16;i=i+1)colors[i*6+:6]<=standard(i);
   end else if(wr)case(port)
    'h3ce:gi<=d[3:0];
    'h3cf:if(gi<=8)gc[gi]<=d;
    'h3c4:si<=d[3:0];
    'h3c5:if(si==2)planes<=d[3:0];
    'h3d4:ci<=d[4:0];
    'h3d5:case(ci)
     12:start[15:8]<=d;
     13:start[7:0]<=d;
     19:pitch<=d;
    endcase
    'h3c0:begin
     phase<=~phase;
     if(!phase)ai<=d[4:0];
     else if(ai<16)begin
       // 200-line EGA monitors use RGBI, 350-line monitors use six bits.
       colors[ai*6+:6]<=mode==7 ? d[5:0] : standard({d[4],d[2:0]});
     end
     else if(ai==18)enabled<=d[3:0];
    end
   endcase
   else if(rd && port=='h3da)phase<=0;
 end
 always @* case(port)
   'h3ce:iodata=gi;
   'h3cf:iodata=gi<=8 ? gc[gi] : 0;
   'h3c4:iodata=si;
   'h3c5:iodata=si==2 ? planes : 0;
   'h3c1:iodata=ai<16 ? colors[ai*6+:6] : enabled;
   'h3d5:iodata=ci==12 ? start[15:8] : ci==13 ? start[7:0] : pitch;
   default:iodata=0;
 endcase
 wire [7:0] rot={d,d}>>gc[3][2:0];
 wire [1:0] wm=gc[5][1:0];
 wire [7:0] mask=gc[8] & (wm==3 ? rot : 8'hff);
 wire [31:0] diff;
 for(genvar k=0;k<4;k=k+1)begin
   wire [7:0] old=latch[k*8+:8];
   wire [7:0] src=wm==2 ? {8{d[k]}} : (wm==3 || gc[1][k]) ? {8{gc[0][k]}} : rot;
   wire [7:0] alu=gc[3][4:3]==1 ? src & old : gc[3][4:3]==2 ? src | old :
                  gc[3][4:3]==3 ? src ^ old : src;
   assign result[k*8+:8]=wm==1 ? old : (alu&mask)|(old&~mask);
   assign diff[k*8+:8]=(old^{8{gc[2][k]}})&{8{gc[7][k]}};
 end
 assign memread=gc[5][3] ? ~(diff[7:0]|diff[15:8]|diff[23:16]|diff[31:24]) :
               latch[gc[4][1:0]*8+:8];
endmodule
