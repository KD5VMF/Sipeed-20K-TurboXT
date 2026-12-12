#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
name=single
mkdir -p logs
mkdir -p build/gw-$name
cp -r tools/examples/DDR-test/*/src build/gw-$name/
cpu=tools/PCXT_MiSTer/rtl/8088
cp "$cpu"/mcl86_*.sv "$cpu"/wrappers/i8088.sv "$cpu"/mcl86_ucode.mem rtl/{ddr_bridge,cpu/xt_bus}.sv build/gw-$name/
nasm -f bin sim/reset.asm -o build/probe.bin
(head -c240 build/probe.bin; tail -c16 build/probe.bin) | xxd -p -c1 >build/gw-$name/probe.hex
python3 scripts/bios.py >logs/post-bios 2>&1
xxd -p -c1 build/xt88.bin >build/gw-$name/xt88.hex
cp rtl/{post.inc,chipset/xt_io.sv} build/gw-$name/
for i in KF8259 KF8253 KF8255; do
  cp tools/PCXT_MiSTer/rtl/KFPC-XT/HDL/$i/HDL/*.sv* build/gw-$name/
done
bash scripts/font.sh
cp video/monitor.sv rtl/video/tmds.sv build/font.hex build/gw-$name/
grep ^IO_LOC.*tmds video/src/top.cst >>build/gw-$name/src/ddr3.cst
echo "create_clock -name pix -period 13.468 [get_nets {display/pclk}]" >>build/gw-$name/src/ddr3.sdc
cp rtl/boot.inc storage/sd_reader.sv rtl/storage/xt_disk.sv build/gw-$name/
cyl=1015
nasm -DCYLINDERS=$cyl -f bin bios/disk.asm -o build/gw-$name/ext.bin
python3 -c "b=bytearray(open('build/gw-$name/ext.bin','rb').read()); b[-1]=(-sum(b))%256; print(b.hex(' ').replace(' ',chr(10)))" >build/gw-$name/disk.hex
tail -8 constraints/sd.cst >>build/gw-$name/src/ddr3.cst
cp usb/{keyboard,translate}.sv rtl/keyboard/scan_fifo.sv usb/hid/usb_hid_host_rom.hex build/gw-$name/
cp usb/hid/core.v build/gw-$name/host.sv
grep '"ulpi_' constraints/usb.cst >>build/gw-$name/src/ddr3.cst
echo "create_clock -name usb -period 16.666 [get_ports {ulpi_clk}]" >>build/gw-$name/src/ddr3.sdc
cp rtl/keyboard/debug.sv build/gw-$name/
printf 'IO_LOC "uart_rx" T13;\nIO_PORT "uart_rx" IO_TYPE=LVCMOS33 PULL_MODE=UP;\n' >>build/gw-$name/src/ddr3.cst
cp rtl/hdd_led.sv build/gw-$name/
sed -n 's/"led"/"hdd_n"/p' constraints/led.cst >>build/gw-$name/src/ddr3.cst
cd build/gw-$name
python3 ../../scripts/board.py
cp ../../rtl/cache.sv .
python3 ../../scripts/fast.py
cp ../../video/cga.sv ../../rtl/speaker.sv .
grep -E "(PA_EN|HP_)" ../../tools/examples/PT8211/src/*.cst >>src/ddr3.cst
sed -i '/IO_PORT "HP_\|IO_PORT "PA_EN/s/PULL_MODE/IO_TYPE=LVCMOS33 PULL_MODE/' src/ddr3.cst
printf 'IO_LOC "key_n" T3;\nIO_PORT "key_n" IO_TYPE=LVCMOS15 PULL_MODE=NONE;\n' >>src/ddr3.cst
python3 ../../scripts/cga.py
python3 ../../scripts/accelerate.py
python3 ../../scripts/single.py single
cat >board.tcl <<'TCL'
set_device -name GW2A-18C GW2A-LV18PG256C8/I7
add_file src/ddr3_memory_interface/ddr3_memory_interface.v
add_file src/gowin_rpll/gowin_rpll.v
foreach f [glob *.sv] {if {![string match *_inst.sv $f]} {add_file $f}}
add_file src/ddr3.cst
add_file src/ddr3.sdc
set_option -top_module ddr3_syn_top
set_option -output_base_name board
set_option -verilog_std sysv2017
if {[file exists boot.inc]} {set_option -use_sspi_as_gpio 1}
run all
TCL
