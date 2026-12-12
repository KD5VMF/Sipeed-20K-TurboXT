import pathlib,subprocess,shutil
P=pathlib.Path
work=P('build/xtbios')
shutil.copytree('tools/8088_bios/src',work,dirs_exist_ok=True)
cfg=work/"config.inc"
s=cfg.read_text()
assert s.count("DEFAULT_FLOPPIES 44h")==1
cfg.write_text(s.replace("DEFAULT_FLOPPIES 44h","DEFAULT_FLOPPIES 00h"))
msg=work/'messages.inc'
banner='\n'.join('        db "' + line + '",13,10' for line in P('bios/banner.txt').read_text().splitlines())
s=msg.read_text()
assert s.count('"XT 8088"')==1
msg.write_text(s.replace('\t\tdb\t"XT 8088"',banner+'\n        db "XT 8088"'))
subprocess.run(['nasm','-O9','-DMACHINE_XT','-f','bin','bios.asm','-o','../xt88.bin'],cwd=work,check=True)
b=P('build/xt88.bin').read_bytes()
assert len(b)==16384 and b[-16]==0xea and b'FigTroniX Turbo XT' in b
print('XT BIOS reset vector',b[-16:].hex())
disk=P('build/disk.bin')
subprocess.run(['nasm','-f','bin','bios/disk.asm','-o',disk],check=True)
b=bytearray(disk.read_bytes())
b[-1]=(-sum(b))&255
assert len(b)==2048 and sum(b)%256==0
disk.write_bytes(b)
