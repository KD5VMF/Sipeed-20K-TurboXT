#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $1 =~ ^nec[0-9]+$ ]]
d=build/test-$1
mkdir -p "$d"
cp build/gw-"$1"/{*.sv,*.svh,xt88.hex} "$d"
cp sim/{tb,bench_tb,io_tb,post_tb}.sv "$d/"
cd "$d"
sed -i '/xt_bus dut/s/);$/,rom[addr[15:0]|1]);/' tb.sv
sed -i '/xt_bus dut/s/);$/,rom[a[15:0]|1]);/' io_tb.sv bench_tb.sv
sed -i "/xt_clocks /c\\ assign cpuclk=0; assign pitclk=0;" bench_tb.sv
sed -i '/xt_bus dut/s/);$/,a[19:16]==15 ? rom[a[13:0]|1] : ram[a|1]);/' post_tb.sv
pit=$(sed -n "s/.*pit<=pit+32'd\([0-9]*\);/\1/p" ../gw-"$1"/board.sv)
sed -i "s/xt_clocks clocks.*/reg [31:0] pit=0;always @(posedge clk)pit<=pit+32'd$pit;assign pitclk=pit[31];assign cpuclk=0;/;s/2000000000/160000000/" io_tb.sv post_tb.sv
sed '/if(writes!=/d;s/test.hex/nec.hex/;s/reset, carry, zero, segment, odd word, I\/O/NEC AAD AAM SET1 NOT1 PUSHA POPA PUSH immediate/;s/module tb;/module isa;/' tb.sv >isa.sv
sed "/^timer:/a\\ mov cx,200\\n.delay: loop .delay" ../../sim/io.asm >timer.asm
for pair in 'timer io' '../../simulation/nec nec' '../../simulation/nec-primes bench' '../../sim/reset test'; do
 nasm -f bin "${pair% *}.asm" -o tmp.bin
 xxd -p -c1 tmp.bin >"${pair#* }.hex"
done
sed 's/wordout,lanes);/wordout,lanes,);/' ../../simulation/ega_cache.sv >cachetest.sv
iverilog -g2012 -o ct cache.sv cachetest.sv
vvp ct
args=()
for file in KF*.sv; do [[ "$file" == *_inst.sv ]] || args+=("$file");done
pids=()
for tb in post_tb bench_tb io_tb tb isa; do
 (verilator --binary --timing -j 6 -Wno-fatal --Mdir obj_$tb --top-module "$tb" types.sv alu.sv bus_control_unit.sv nec_decode.sv nec_divider.sv v33.sv xt_bus.sv xt_io.sv "${args[@]}" "$tb.sv" >compile-$tb 2>&1 && obj_$tb/V$tb) &
 pids+=($!)
done
for pid in "${pids[@]}";do wait "$pid";done
