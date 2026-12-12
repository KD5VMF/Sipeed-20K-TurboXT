"""Add MC6845 cursor readback for adapter detection in generated board."""
from pathlib import Path
p=Path('board.sv')
s=p.read_text()
key='  wire [7:0] rd=op==1 && selected ? disk :'
assert s.count(key)==1
p.write_text(s.replace(key,"""  reg [4:0] cr_index=0;
  reg [13:0] cr_cursor=0;
  always @(posedge sys) if(valid && op==2) case(a[15:0])
    16'h3d4: cr_index<=d[4:0];
    16'h3d5: case(cr_index)
      14: cr_cursor[13:8]<=d[5:0];
      15: cr_cursor[7:0]<=d;
    endcase
  endcase
"""+key+"""
       op==1 && a[15:0]==16'h3d5 && cr_index[4:1]==7 ?
         (cr_index[0] ? cr_cursor[7:0] : {2'b0,cr_cursor[13:8]}) :"""))
