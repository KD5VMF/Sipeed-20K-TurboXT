from pathlib import Path
def edit(file,*pairs):
 p=Path(file)
 s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,a
  s=s.replace(a,b)
 p.write_text(s)
# Aligned opcode pairs share a line and have no externally visible side effects.
edit('cache.sv',('output reg [3:0] lanes);','output reg [3:0] lanes,output reg [7:0] following);'),
 *[('rd<='+a+'[8*target[3:0]+:8];','following<='+a+'[16*target[3:1]+8+:8];rd<='+a+'[8*target[3:0]+:8];') for a in ['hitdata','line']])
rom=bytes.fromhex(Path('xt88.hex').read_text())
assert len(rom)==16384
Path('code.hex').write_text(''.join(f'{h:02x}{l:02x}\n' for l,h in zip(rom[::2],rom[1::2])))
edit('board.sv',('  cache l1','  wire [7:0] next_ram;\n  cache l1'),
 ('planes,latch,wordout,lanes);','planes,latch,wordout,lanes,next_ram);'),
 ('''  reg [7:0] rom[0:16383], rom_q;
  initial $readmemh("xt88.hex",rom);
  always @(posedge sys) rom_q<=rom[a[13:0]];''','''  reg [15:0] rom[0:8191], code_q;
  initial $readmemh("code.hex",rom);
  always @(posedge sys) code_q<=rom[a[13:1]];
  wire [7:0] rom_q=a[0] ? code_q[15:8] : code_q[7:0];'''),
 ("rd,a,d,op,valid,2'b00);","rd,a,d,op,valid,2'b00,a>=20'hfc000 ? code_q[15:8] : next_ram);"))
