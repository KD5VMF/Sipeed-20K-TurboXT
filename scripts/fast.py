from pathlib import Path
import re
p=Path('board.sv')
s=p.read_text()
a=s.index('  reg [3:0] init_sync')
b=s.index('  Gowin_rPLL pll(')
logic=s[a:b]
logic=logic.replace('ddr_bridge bridge(clk,clk_x1,reset,init_calib_complete,\n    mem_access,op==6,a,d,ram_q,ready,','''wire launch,store,idle;
  wire [19:0] target;
  wire [7:0] value;
  wire [127:0] line;
  cache l1(clk,reset,mem_access,op==6,a,d,ram_q,ready,launch,store,target,value,line,idle);
  ddr_bridge bridge(clk,clk_x1,reset,init_calib_complete,
    launch,store,target,value,line,idle,''')
assert 'cache l1' in logic
logic=re.sub(r'\bclk\b','sys',logic).replace('display(sys,rst_n','display(clk,rst_n,sys')
hz=39825000
logic=logic.replace('phase==9','phase==4').replace('phase>=5','phase>=2')
logic=logic.replace('189800000',str(round(1193182*2**32/hz))).replace('baud==233','baud==345').replace('reg [7:0] baud','reg [8:0] baud')
s=s[:a]+'  wire sys;\n'+logic+s[b:].replace('.clkout(memory_clk)', '.sys(sys),.clkout(memory_clk)')
p.write_text(s)
def change(file,*pairs):
 p=Path(file);s=p.read_text()
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y)
 p.write_text(s)
change('ddr_bridge.sv',('[7:0] rd','[127:0] rd'),('reg [7:0] value,result;','reg [7:0] value; reg [127:0] result;'),('response[8*latched[3:0]+:8]','response'))
change('xt_bus.sv',(".cycle_accrate(1'b1)",".cycle_accrate(1'b0)"))
change('src/gowin_rpll/gowin_rpll.v',('module Gowin_rPLL (','module Gowin_rPLL (sys,'),('wire clkoutd_o;', 'output sys;'),('CLKOUTD(clkoutd_o)','CLKOUTD(sys)'),('DYN_SDIV_SEL = 2;', 'DYN_SDIV_SEL = 10;'))
change('monitor.sv',('       rst_n,','       rst_n,input wire sys,'),('always @(posedge clk)','always @(posedge sys)'))
change('sd_reader.sv',('2 : 39','3 : 59'))
change('translate.sv',('13500000','19912500'),('1350000','1991250'),('[23:0] timer','[24:0] timer'))
if Path('debug.sv').exists():
 change('debug.sv',('[7:0] delay=0, data=0;', '[8:0] delay=0;reg [7:0] data=0;'),('116','172'),('233','345'))
with open('src/ddr3.sdc','a') as f:
 f.write('create_clock -name sys -period 25.10 [get_nets {sys}]\nset_clock_groups -asynchronous -group [get_clocks {sys}] -group [get_clocks {usb}] -group [get_clocks {clk_x1 clk_x4 clk}] -group [get_clocks {pix}]\n')
