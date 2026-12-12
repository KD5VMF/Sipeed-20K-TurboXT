# Use the DDR PLL's divided output as the core clock. The bus reference is
# sampled as data by the BIU. Preserve USB, pixel, PIT, SPI and UART rates.
from pathlib import Path
import sys
hz=49781250
def edit(file,*pairs):
 p=Path(file);s=p.read_text()
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y)
 p.write_text(s)
edit('src/gowin_rpll/gowin_rpll.v',('DYN_SDIV_SEL = 10;', 'DYN_SDIV_SEL = 8;'))
edit('src/ddr3.sdc',('period 25.10','period 20.08'))
edit('board.sv',('reg [3:0] phase','reg [31:0] phase'),('phase==4 ? 0 : phase+1',"phase+32'd"+str(round(2**32*12e6/hz))),('phase>=2','phase[31]'),('baud==345','baud==431'),(str(round(1193182*2**32/39825000)),str(round(1193182*2**32/hz))))
edit('translate.sv',('19912500','24890625'),('1991250','2489062'))
edit('debug.sv',('172','215'),('345','431'))
edit('sd_reader.sv',('3 : 59','4 : 74'),('[5:0] div','[6:0] div'))
edit('hdd_led.sv',('3186000','3982500'))
