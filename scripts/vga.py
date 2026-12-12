from pathlib import Path as P
# 16 RGBI, 16 gray, 216 RGB cube and 8 black entries. Programmable via 3C8/9.
with open('palette.hex','w') as f:
 for i in range(256):
  if i<16:r,g,b=[42*((i>>j)&1)+21*(i>>3) for j in (2,1,0)]
  elif i<32:r=g=b=round((i-16)*63/15)
  elif i<248:r,g,b=[round(((i-32)//j%6)*63/5) for j in (36,6,1)]
  else:r=g=b=0
  if i==6:g=21
  print(f'{r*4096+g*64+b:05x}',file=f)
p=P('board.sv')
s=p.read_text().replace('  wire mem_access=',"""  reg vga=0;
  wire videoreq,vbusy,tested;
  reg [1:0] good=0;
  wire [19:0] videoaddr;
  wire iow=valid && op==2;
  always @(posedge sys)begin
    good<={good[0],tested};
    if(iow && a[15:0]==16'h3c3)vga<=d[0];
  end
  wire mem_access=""").replace("a<20'ha0000","a<20'ha0000 || (vga && a[19:16]==10)")
s=s.replace('target,value,line,idle);','target,value,line,idle && !vbusy);').replace('    launch,store,target,value,line,idle,app_addr','    launch || videoreq,store && !videoreq,videoreq ? videoaddr : target,value,line,idle,app_addr')
s=s.replace('op==1 && selected ? disk :',"""op==1 && selected ? disk :
       op==1 && a[15:0]==16'h3c3 ? {6'b0,good[1],vga} :""")
s=s.replace('tmds_clk_n,\n     valid','''tmds_clk_n,
     vga,iow && a[15:0]==16'h3c8,iow && a[15:0]==16'h3c9,
     idle && ready,idle,line,videoreq,vbusy,videoaddr,tested,
     valid''')
assert 'idle && ready' in s
p.write_text(s)
p=P('monitor.sv')
s=p.read_text().replace('    input wire wr,','''    input wire vga,di,dd,avail,idle,input wire [127:0] line,
    output wire issue,busy,output wire [19:0] va,output wire tested,
    input wire wr,''').replace(' wire [23:0] rgb;',''' wire [23:0] cg,vg;
 wire active;
 wire [23:0] rgb=active ? vg : cg;
 vga13 scan(sys,pclk,vga,x,y,value,di,dd,avail,idle,line,issue,busy,va,tested,active,vg);''').replace('px,py,rgb);','px,py,cg);')
p.write_text(s)
# If a CPU access arrives during a scan burst, retain its payload until
# the bridge is idle. Writes still retire only on the bridge ACK.
p=P('cache.sv')
s=p.read_text()
assert 'if(wr) begin' in s
s=s.replace('if(wr) begin','if(!idle)state<=4;\n       else if(wr) begin')
s=s.replace('     2:if(hitdata',"""     4:if(idle) begin
       if(store)begin mem[target[12:4]]<=0;launch<=1;state<=3;end
       else state<=2;
     end
     2:if(hitdata""")
p.write_text(s)
