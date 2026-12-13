from pathlib import Path as P
p=P('board.sv')
s=p.read_text()
s=s[:s.index('  // Find DOS622')] + '''  wire [2:0] stage;
  wire [7:0] outbound,heads;
  wire [5:0] tracksize;
  wire [9:0] lastc;
  wire [22:0] length;
  wire [31:0] sector;
  wire mounted,rejected,done,failed,ask,put,gotbyte,permit;
  findimg mount(sys,req,writing,lba,sd_status,sd_byte,index,fill,ask,put,sector,
    mounted,rejected,done,failed,gotbyte,stage,heads,tracksize,lastc,length,permit);
  sd_rw reader(sys,miso,ask,put,outbound,sector,cs,sck,mosi,sd_status,index,sd_byte,fill,permit);
''' + s[s.index('  hdd_led activity'):]
s=s.replace('fill && mounted,sd_byte,outbound);','gotbyte,sd_byte,outbound,heads,tracksize,lastc,length);')
p.write_text(s)
p=P('sd_reader.sv')
s=p.read_text().replace('output reg fill=0);','output reg fill=0,input permit);')
s=s[:s.index(' // Restrict writes')]+''' // Full-chain mapping checked by findimg before any CMD24.
 wire allowed=permit;
'''+s[s.index(' reg [2:0] bitno'):]
p.write_text(s)
p=P('xt_disk.sv')
s=p.read_text().replace('backend_out);','''backend_out,
 input [7:0] heads,input [5:0] tracksize,input [9:0] lastc,input [22:0] length);''')
s=s.replace('cyl>=CYLINDERS || head>=64 || sec==0','cyl>lastc || head>=heads || sec==0 || sec>tracksize')
s=s.replace(' assign lba=(cyl*64+head)*63+sec-1;', ''' reg [18:0] row;
 reg [24:0] start;
 always @(posedge clk) begin
  row<=cyl*heads+head;
  start<=row*tracksize;
 end
 assign lba=start+sec-1'b1;''')
s=s.replace('      4:rd<=req', '''      1:rd<=length[7:0];
      2:rd<=length[15:8];
      3:rd<={1'b0,length[22:16]};
      5:rd<=lastc[7:0];
      6:rd<={lastc[9:8],tracksize};
      7:rd<=heads-1'b1;
      4:rd<=req''')
s=s.replace('sec<63','sec<tracksize').replace('head<63','head+1\'b1<heads')
p.write_text(s)
s=P('../../bios/disk.asm').read_text()
s=s[:s.index('geometry:')]+'''geometry:
 mov dx,305h
 in al,dx
 mov ch,al
 inc dx
 in al,dx
 mov cl,al
 inc dx
 in al,dx
 mov dh,al
 mov dl,1
 jmp ok
size:
 mov dx,301h
 in al,dx
 mov bl,al
 inc dx
 in al,dx
 mov bh,al
 inc dx
 in al,dx
 xor ah,ah
 mov cx,ax
 mov dx,bx
 mov ah,3
 jmp success
'''+s[s.index('transfer:'):]
P('auto.asm').write_text(s)
p=P('board.sv')
s=p.read_text().replace('wire [7:0] rd=op==1 && selected ? disk :',"""wire [7:0] rd=op==1 && a[15:0]==16'h308 ? {5'b0,stage} :
       op==1 && selected ? disk :""")
p.write_text(s)
p=P('auto.asm')
s=p.read_text().replace('%include "video13.inc"',P('../../bios/video13.inc').read_text().replace(' pop di\n pop es\n pop dx',' call image_check\n pop di\n pop es\n pop dx',1)+'\n%include "image_status.inc"')
assert 'call image_check' in s
p.write_text(s)
# Compare before narrowing the last partial cylinder to the 22-bit disk bus.
p=P('xt_disk.sv')
s=p.read_text().replace('wire invalid=', 'wire invalid_chs=').replace(" assign lba=start+sec-1'b1;", """ wire [24:0] full_lba=start+sec-1'b1;
 wire invalid=invalid_chs || full_lba>=length;
 assign lba=full_lba[21:0];""")
p.write_text(s)
# Bring DDR up only after PLL lock. Retry only during initial calibration.
p=P('board.sv')
s=p.read_text().replace('  reg [11:0] start_count=0;', '''  reg [23:0] guard=0;
  reg [2:0] calibrated=0,locked=0;
  reg [14:0] settle=0;
  reg [11:0] start_count=0;''')
s=s.replace('  always @(posedge clk) if(!rst_n) start_count<=start_count+1;', '''  always @(posedge clk) begin
    calibrated<={calibrated[1:0],init_calib_complete};
    locked<={locked[1:0],pll_lock};
    if(!rst_n)start_count<=start_count+1'b1;
    if(!rst_n || !locked[2])settle<=0;
    else if(!settle[14])settle<=settle+1'b1;
    if(!calibrated[2]) begin
      guard<=guard+1'b1;
      if(&guard)start_count<=0;
    end
  end''').replace('.rst_n           (rst_n),','.rst_n           (settle[14]),')
assert '(settle[14]),' in s
p.write_text(s)
