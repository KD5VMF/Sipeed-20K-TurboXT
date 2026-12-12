from pathlib import Path
import json,sys
layout=json.loads(Path('../../storage/single.json').read_text())
mount=Path('../../rtl/storage/single.inc').read_text()
for n,v in layout.items():mount=mount.replace('@'+n+'@',f"32'h{v:08x}")
assert '@MBR@' not in mount
p=Path('board.sv')
s=p.read_text()
s=s[:s.index('  wire failed=sd_status')]+mount+s[s.index('  hdd_led activity'):]
s=s.replace('fill,sd_status[7],hdd_n','fill,failed,hdd_n').replace('CYLINDERS(991)','CYLINDERS(1015)').replace('index,fill,source,);','index,fill && mounted,sd_byte,outbound);')
s=s.replace('telemetry=status==0','telemetry=rejected ? (8\'hb0 | stage) : sd_status[7] ? sd_status : status==0')
assert 'sd_byte,outbound' in s and 'CYLINDERS(1015)' in s
p.write_text(s)
s=Path('../../storage/sd_rw.sv').read_text().replace('fast ? 2 : 39','fast ? 4 : 74')
s=s[:s.index(' wire image=')]+''' // Restrict writes to the DOS partition, preserving both boot records.
 wire allowed=lba>=6292160 && lba<10384576;
'''+s[s.index(' reg [2:0] bitno'):]
s=s.replace(' always @(posedge clk) begin\n   fill<=0;', ''' reg [24:0] startup=0;
 reg [2:0] retries=0;
 reg initialized=0;
 always @(posedge clk) begin
   if(status==64)initialized<=1;
   if(!initialized && status[7] && retries!=7)begin
     startup<=0;retries<=retries+1'b1;cs<=1;sck<=0;status<=0;
     state<=0;bitno<=0;n<=0;tx<=255;div<=0;tries<=0;fast<=0;
   end else if(!(&startup))begin startup<=startup+1'b1;cs<=1;sck<=0;end
   else begin
   fill<=0;''').replace('endmodule',' end\nendmodule')
Path('sd_reader.sv').write_text(s)
if sys.argv[1]=='singleslow':
 exec(Path('../../scripts/vhd.py').read_text().split('# Reproduce the constrained, qualified VHD build.')[1])
else:
 p=Path('src/ddr3.sdc')
 p.write_text(p.read_text().replace('period 10 -','period 9.8 -').replace('period 20.08','period 19.9'))
 p=Path('sd_reader.sv')
 p.write_text(p.read_text().replace('fast ? 4 : 74','fast ? 3 : 74'))
