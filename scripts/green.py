"""Apply the frame-latched S2 palette to both video modes before TMDS."""
from pathlib import Path
p=Path('cga.sv')
s=p.read_text().replace('[23:0] rgb);','[23:0] rgb,output wire [1:0] palette_select);')
s=s.replace('tint=0;', 'tint=1;').replace('reg [1:0] t=0;', 'reg [1:0] t=1;\n assign palette_select=t;')
a=s.index('   case(t)')
b=s.index('   endcase',a)+len('   endcase')
p.write_text(s[:a]+'   rgb<={r,g,b};'+s[b:])
p=Path('monitor.sv')
s=p.read_text().replace(' wire [23:0] rgb=active ? vg : cg;', ''' wire [23:0] rgb;
 wire [1:0] tint;
 wire [10:0] rawx;
 wire [9:0] rawy;
 phosphor screen(pclk,tint,active ? vg : cg,rawx,rawy,rgb,px,py);''')
assert 'frames,px,py,cg);' in s
p.write_text(s.replace('frames,px,py,cg);','frames,rawx,rawy,cg,tint);'))
