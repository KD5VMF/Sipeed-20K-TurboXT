#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
n=${1:-safevga}
case "$n" in safevga|safevgatrace) ;; *) exit 2;; esac
mkdir -p build/gw-$n
cd build/gw-$n
cp -r ../gw-single/{src,board.tcl,*.sv,*.svh,*.inc,*.mem,*.hex} .
if [[ $n == *vga* ]];then
 cp ../../video/vga13.sv .
 python3 ../../scripts/vga.py
 nasm -DCYLINDERS=1015 -DVGA13 -I../../bios/ -f bin ../../bios/disk.asm -o ext.bin
 python3 -c "b=bytearray(open('ext.bin','rb').read());assert len(b)==2048 and not b[-1];b[-1]=(-sum(b))%256;print(b.hex(' ').replace(' ',chr(10)))" >disk.hex
fi
python3 ../../scripts/cgafix.py
if [[ $n == *trace ]];then python3 ../../scripts/bltrace.py;fi
