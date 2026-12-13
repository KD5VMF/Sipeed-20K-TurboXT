#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -e build/gw-nec163 ]]; then mv -T build/gw-nec163 "$(mktemp -d build/previous-nec163.XXXXXXXX)"; fi
scripts/build.sh --prepare
mkdir -p build/gw-green
cd build/gw-green
cp -r ../gw-safevga/{src,board.tcl,*.sv,*.svh,*.inc,*.mem,*.hex} .
cp ../../video/phosphor.sv .
python3 ../../scripts/green.py
cd ../..
n=auto4
mkdir -p build/gw-$n
cd build/gw-$n
cp -r ../gw-green/{src,board.tcl,*.sv,*.svh,*.inc,*.mem,*.hex} .
cp ../../rtl/storage/findimg.sv .
python3 ../../scripts/findimg.py
cd ../..
GENERATE_ONLY=1 scripts/nec.sh nec163 10 1
cd build/gw-nec163
cp ../../rtl/performance/xt_bus.sv .
python3 ../../scripts/fast-nec.py
sed -i "s/period 13.468/period 13.2/" src/ddr3.sdc
