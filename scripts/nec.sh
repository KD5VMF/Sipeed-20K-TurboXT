#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
[[ $1 =~ ^nec[0-9]+$ ]]
mkdir build/gw-"$1"
cd build/gw-"$1"
cp -r ../gw-auto4/{src,board.tcl,*.sv,*.svh,*.inc,*.mem,*.hex,auto.asm} .
cp ../../rtl/ega/*.sv .
python3 ../../scripts/ega.py
nasm -l ext.lst -DCYLINDERS=1015 -DVGA13 -I../../bios/ -f bin auto.asm -o ext.bin
python3 -c "b=bytearray(open('ext.bin','rb').read());assert len(b)==2048 and not b[-1];b[-1]=(-sum(b))%256;print(b.hex(' ').replace(' ',chr(10)))" >disk.hex
rm mcl86*.sv i8088.sv
cp ../../third_party/nec33/*sv* .
cp ../../rtl/nec/xt_bus.sv .
sed -i "/default_nettype none/d" nec_divider.sv
sed -i -E "s/^( +)output  +/\1output logic /;s/output logic reg/output reg/;s/output logic logic/output logic/" alu.sv bus_control_unit.sv nec_decode.sv nec_divider.sv v33.sv
sed -i 's/output \[/output logic [/' alu.sv
sed -i '/^foreach/i add_file types.sv' board.tcl
sed -i 's/if {\!/if {$f ne "types.sv" \&\& !/' board.tcl
python3 ../../scripts/nec-config.py "${2:-10}"
python3 ../../scripts/nec-video.py
if [[ ${3:-0} != 0 ]];then sed -i "/^run all/i set_option -place_option $3" board.tcl;fi
if [[ ${GENERATE_ONLY:-0} == 1 ]]; then exit 0; fi
../../scripts/gowin.sh board.tcl >runlog 2>&1
cd ../..
python3 scripts/timing.py "$1"
