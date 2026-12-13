#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/compare-nec
nasm -f bin simulation/nec-primes.asm -o build/compare-nec/bench.bin
xxd -p -c1 build/compare-nec/bench.bin >build/compare-nec/bench.hex
cd build/compare-nec
for build in "$@";do
 [[ $build =~ ^nec[0-9]+$ ]]
 opts=()
 d=../gw-$build
 if grep -q following "$d"/xt_bus.sv;then opts=(-DPAIRS);fi
 verilator --binary --timing -j 10 -Wno-fatal --Mdir obj_$build --top-module bench_cache "${opts[@]}" -I"$d" "$d"/{types,alu,bus_control_unit,nec_decode,nec_divider,v33,xt_bus,cache}.sv ../../simulation/nec-cache.sv >compile-$build 2>&1
 echo "$build"
 obj_$build/Vbench_cache
done
