#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh --prepare
d=build/gw-safevga
cp "$d"/{mcl86_ucode.mem,font.hex} build/
for pair in reset:test io:io; do
 nasm -f bin "sim/${pair%:*}.asm" -o "build/${pair#*:}.bin"
 xxd -p -c1 "build/${pair#*:}.bin" >"build/${pair#*:}.hex"
done
scripts/tune-test.sh
iverilog -g2012 -s disk_tb -o build/disk_tb sim/disk_tb.sv rtl/storage/xt_disk.sv
vvp build/disk_tb
for pair in keys:usb/translate hdd:rtl/hdd_led cga:video/cga sdclock:storage/sd_reader sdwrite:storage/sd_rw;do
 t=${pair%:*}
 iverilog -g2012 -s test -o "build/$t" "${pair#*:}.sv" "tests/$t.sv"
 (cd build && vvp "$t")
done
