from pathlib import Path
p=Path('board.sv')
s=p.read_text().replace('    hdd_n,uart_rx','    PA_EN,HP_BCK,HP_WS,HP_DIN,key_n,hdd_n,uart_rx').replace('  output hdd_n;', '  output PA_EN,HP_BCK,HP_WS,HP_DIN; input key_n; output hdd_n;')
s=s.replace('  monitor display','  speaker_dac audio(sys,reset,speaker,HP_BCK,HP_WS,HP_DIN,PA_EN);\n  monitor display')
s=s.replace("a[19:12]==8'hb8,a[11:0],d,valid && op==2 && a[15:1]==15'h1ea);","a[19:14]==6'h2e,a[13:0],d,valid && op==2 && a[15:1]==15'h1ea,valid && op==2 && a[15:1]==15'h1ec,key_n);")
p.write_text(s)
p=Path('monitor.sv')
s=p.read_text().replace('[11:0] addr','[13:0] addr').replace('input wire crtc','input wire crtc,control,key_n')
s=s[:s.index(' reg [7:0] font')]+''' wire [10:0] px;
 wire [9:0] py;
 wire [23:0] rgb;
 cga renderer(sys,pclk,wr,crtc,control,key_n,addr,value,x,y,frames,px,py,rgb);
 always @(posedge pclk) begin
   if(!hdmi_rst_n) begin x<=0;y<=0;frames<=0;end
   else if(x==1649) begin
     x<=0;
     if(y==749) begin y<=0;frames<=frames+1;end
     else y<=y+1;
   end else x<=x+1;
 end
''' +s[s.index(' wire [39:0] sym;'):]
s=s[:s.index('   wire [7:0] intensity')]+'''   wire [7:0] intensity=rgb[k*8+:8];
'''+s[s.index('   tmds encoder'):]
p.write_text(s)
