#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=build/gw-${1:-safevga}
cpu=("$d"/mcl86_*.sv "$d"/i8088.sv "$d"/xt_bus.sv)
iverilog -g2012 -s tb -o build/fasttb "${cpu[@]}" sim/tb.sv 2>build/fasttb.log
(cd build && vvp fasttb)
iverilog -g2012 -s test -o build/fastcache "$d"/cache.sv tests/cache.sv
vvp build/fastcache
iverilog -g2012 -s test -o build/busycache "$d"/cache.sv tests/cache_busy.sv
vvp build/busycache
(cd "$d" && iverilog -g2012 -s test -o ../vgatb vga13.sv ../../tests/vga13.sv && vvp ../vgatb)
args=()
for file in "$d"/KF*.sv;do [[ "$file" == *_inst.sv ]] || args+=("$file");done
sed "s/xt_clocks clocks/xt_clocks #(.REF50(1)) clocks/" sim/io_tb.sv >build/io_tb.sv
verilator --binary --timing -j 12 -Wno-fatal --Mdir build/fastio -I"$d" --top-module io_tb "${cpu[@]}" rtl/cpu/xt_clocks.sv "$d"/xt_io.sv "${args[@]}" build/io_tb.sv >build/fastio.log 2>&1
(cd build && fastio/Vio_tb +mode=2)
