nasm -f bin build/xtbios/fnt80-FF.inc -o build/upper.bin
(dd if=build/xt88.bin bs=1 skip=$((0x3a6e)) count=1024 status=none; cat build/upper.bin) | xxd -p -c1 >build/font.hex
test "$(wc -l < build/font.hex)" = 2048
