from pathlib import Path
def change(name,*pairs):
 p=Path(name+'.sv')
 s=p.read_text()
 for a,b in pairs:
  assert a in s,a
  s=s.replace(a,b)
 p.write_text(s)
change('cache',('input idle);','''input idle,input [31:0] planar_data,input [3:0] planes,
 output reg [31:0] latch,output reg [31:0] wordout,output reg [3:0] lanes);'''),
('target<=address;',"""wordout<=address[19:18]==3 ? planar_data : {4{wd}};
       lanes<=address[19:18]==3 ? planes : (4'b1<<address[1:0]);
       target<=address;"""),
('rd<=hitdata','if(target[19:18]==3)latch<=hitdata[32*target[3:2]+:32];\n       rd<=hitdata'),
('rd<=line','if(target[19:18]==3)latch<=line[32*target[3:2]+:32];\n         rd<=line'))
change('ddr_bridge',('input [7:0] wd','input [31:0] wd,input [3:0] lanes'),
('[7:0] value','[35:0] value'),('[7:0] payload','[35:0] payload'),
('value<=wd','value<={lanes,wd}'),('{16{payload}}','{4{payload[31:0]}}'),("16'h1<<latched[3:0]","{12'b0,payload[35:32]}<<{latched[3:2],2'b00}"))
change('board',('reg vga=0;',"""wire [2:0] mode_ega;
  wire vga=mode_ega[0];
  wire ega=|mode_ega[2:1];
  wire [31:0] latch,planar_data,wordout;
  wire [3:0] planes,lanes,enabled;
  wire [7:0] emem,eio,pitch;
  wire [15:0] origin;
  wire [95:0] colors;
  wire ea=ega && a[19:16]==10;
  wire [19:0] physical_addr=ea ? {2'b11,a[15:0],2'b00} : a;"""),
("if(iow && a[15:0]==16'h3c3)vga<=d[0];",""),
('  wire mem_access',"""  planar card(sys,reset,iow,valid && op==1,a[15:0],d,latch,mode_ega,planes,planar_data,emem,eio,origin,pitch,colors,enabled);
  wire mem_access"""),('op==6,a,d,ram','op==6,physical_addr,d,ram'),
('idle && !vbusy);','idle && !vbusy,planar_data,planes,latch,wordout,lanes);'),
('target,value,line,idle,app','target,wordout,lanes,line,idle,app'),
('op<2 ? io',"""op==1 && ega && (a[15:0]=='h3c1 || a[15:1]=='h1e2 || a[15:1]=='h1e7 || a[15:0]=='h3d5) ? eio :
       op<2 ? io"""),('? ram_q :','? (ea ? emem : ram_q) :'),
('     vga,iow','     mode_ega,origin,pitch,colors,enabled,iow'))
change('monitor',('input wire vga,di','input [2:0] vm,input [15:0] origin,input [7:0] pitch,input [95:0] colors,input [3:0] enabled,input wire di'),
('pclk,vga,x','pclk,vm,origin,pitch,colors,enabled,x'))
change('cga',('tint=1','tint=0'))
p=Path('auto.asm')
s=p.read_text().replace(' call image_check',' call image_check\n mov dx,3c3h\n in al,dx\n test al,80h\n jz .normal\n call ega_test\n.normal:')
p.write_text(s[:s.index('video_service:')]+'%include "ega.inc"\n'+s[s.index('%include "image_status.inc"'):])
# Hold S2 at extension initialization or send serial BREAK during POST.
change('board',('wire [2:0] mode_ega;',"""wire [2:0] mode_ega;
  reg [1:0] debug_rx=3,button=3;
  reg [18:0] low_count=0;
  reg selftest=0;
  always @(posedge sys)begin
    debug_rx<={debug_rx[0],uart_rx};
    button<={button[0],key_n};
    if(reset || debug_rx[1])low_count<=0;
    else if(!(&low_count))low_count<=low_count+1'b1;
    if(reset)selftest<=0;
    else if(&low_count)selftest<=1;
  end"""),("{6'b0,good[1],vga}","{selftest || !button[1],5'b0,good[1],vga}"))
s=p.read_text().replace(' push word [449h]',' push word [450h]\n push word [462h]\n push word [449h]').replace(' pop word [449h]',' pop word [449h]\n pop word [462h]\n pop word [450h]')
s=s.replace(' call image_check',' push si\n mov si,ega_banner\n call image_print\n pop si\n call image_check')
p.write_text(s)
# The base ROM labels the equipment bits before scanning option ROMs.
# Retain 80-column color text equipment bits for the legacy POST console.
rom=Path('xt88.hex')
b=bytes.fromhex(rom.read_text())
assert len(b)==16384 and b.count(b'CGA (80x25)')==1 and b.count(b'CGA (40x25)')==1
b=b.replace(b'CGA (80x25)',b'EGA (80x25)').replace(b'CGA (40x25)',b'EGA (40x25)')
rom.write_text(b.hex(' ').replace(' ','\n')+'\n')
# The BIU samples both edges synchronously. Three core ticks per bus period.
change('board',("32'd1035321683","32'd1431655765"),
       ('wire intr,scan_ready,speaker;','wire intr,scan_ready,speaker;'),
       ('scan,scan_valid,online);','scan,scan_valid,online,diag_key);'),
       ('reg selftest=0;', 'wire diag_key;\n  reg selftest=0;'),
       ('else if(&low_count)','else if(diag_key || &low_count)'))
change('keyboard',('output connected);','output connected,output diag_key);'),
 (' translate convert',' assign diag_key=debug_valid && usage==255;\n translate convert'))
# Post stores only once accepted by the ordered bridge. Hits don't use DDR.
change('cache',('if(!idle)state<=4;', 'if(wr && !idle)state<=4;'),
 ('launch<=1;state<=3;\n       end else state<=2;', 'launch<=1;state<=1;\n       end else state<=2;'),
 ('mem[target[12:4]]<=0;launch<=1;state<=3;', 'mem[target[12:4]]<=0;launch<=1;state<=1;'),
 ('end else begin launch<=1;state<=3;end','end else if(idle)begin launch<=1;state<=3;end'))
