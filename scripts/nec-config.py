from pathlib import Path
import sys
rom=Path('xt88.hex')
b=bytes.fromhex(rom.read_text())
for a,v in [(b'Intel 8088 Compatible FPGA Computer',b'V20-class XT   NEC native-mode FPGA'),(b'XT 8088 BIOS',b'XT V20+ BIOS')]:
 assert a in b and len(v)<=len(a)
 b=b.replace(a,v.ljust(len(a)))
rom.write_text(b.hex(' ').replace(' ','\n')+'\n')
div=int(sys.argv[1])
assert div in (8,10,12,14,16,18,20)
hz=398250000/div
baud=round(hz/115200)
for name,pairs in {
 'src/gowin_rpll/gowin_rpll.v':[('DYN_SDIV_SEL = 8','DYN_SDIV_SEL = '+str(div))],
 'src/ddr3.sdc':[('19.9',str(round(1e9/hz-.05,3)))],
 'board.sv':[('102943933',str(round(1193182*2**32/hz))),('baud==431','baud=='+str(baud-1))],
 'translate.sv':[('FIRST=24890625, AGAIN=2489062','FIRST=%d, AGAIN=%d'%(hz/2,hz/20))],
 'debug.sv':[('215',str(baud//2-1)),('431',str(baud-1))],
 'sd_reader.sv':[('fast ? 3 : 74','fast ? %d : %d'%(max(1,round(hz/12500000)-1),round(hz/660000)-1))],
}.items():
 p=Path(name)
 s=p.read_text()
 for a,v in pairs:
  assert a in s
  s=s.replace(a,v)
 p.write_text(s)
