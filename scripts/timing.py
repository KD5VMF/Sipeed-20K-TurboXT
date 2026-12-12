#!/usr/bin/env python3
import pathlib,re,sys
folder=pathlib.Path('build/gw-'+sys.argv[1]+'/impl/pnr')
report=(folder/'board_tr_content.html').read_text()
text=' '.join(re.sub('<[^>]*>', ' ',report).split())
for analysis in ['Setup','Hold']:
 n=int(re.search('Numbers of '+analysis+' Violated Endpoints (\\d+)',text)[1])
 print(analysis,'violated endpoints',n)
 if n:sys.exit(1)
for clock in ['clk_x1','clk_x4','clk','pix','usb','sys']:
 m=re.search(r'\b'+clock+r' ([.\d]+)\(MHz\) ([.\d]+)\(MHz\)',text)
 if m:
  spec,actual=map(float,m.groups())
  print(clock, 'target MHz',spec,'Fmax MHz',actual,'period margin ns',round(1000/spec-1000/actual,3))
  if actual<spec:sys.exit(1)
 elif clock in ['clk','clk_x1','clk_x4'] or sys.argv[1] in ['safevga','safevgatrace','single','singleslow','vhd','writable','speed','sprint','turbo','cga','fast']:sys.exit(1)
for row in (folder/'board.rpt.txt').read_text().splitlines():
 if re.match(r'^\s*(Logic |--LUT,ALU|--Logic Register as FF|BSRAM |DSP |rPLL |IOLOGIC )',row) and '|' in row:print(row.strip())
