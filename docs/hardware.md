> **8088 archive** · For the current NEC build use the [EGA guide](ega.md). The instructions and measurements below apply to the [original checkout](https://github.com/KD5VMF/Sipeed-20K-TurboXT/tree/1876b4e8c815f43a595aed69e28628c4b16215b6).

# Inside the XT

[Home](../README.md) · [Build stages](build.md) · [Bench notes](lab.md)

![Hardware map](art/system.svg)

## CPU and motherboard

The [bus wrapper](../rtl/cpu/xt_bus.sv) latches the multiplexed address and maximum-mode status. The MCL86 core is configured for 8088 operation with an 8-bit external path. The generated design uses the divided DDR PLL output for the core clock and a phase accumulator as a 12 MHz bus reference. The [clock adjustments](../scripts/accelerate.py) preserve independent PIT, UART, SD, keyboard and display timing. Accelerated instruction timing prevents a direct equivalence to a historic 12 MHz processor.

| Address | Role | Source |
|---|---|---|
| 00000h–9FFFFh | 640 KiB of conventional RAM | [Cache](../rtl/cache.sv) and [DDR bridge](../rtl/ddr_bridge.sv) |
| A0000h–AFFFFh | VGA aperture while enabled | [VGA integration](../scripts/vga.py) |
| B8000h–BBFFFh | CGA text and graphics mirror | [CGA renderer](../video/cga.sv) |
| C8000h–C87FFh | Disk and video option ROM | [Disk](../bios/disk.asm) and [video](../bios/video13.inc) |
| FC000h–FFFFFh | 16 KiB system BIOS, including the reset vector | [BIOS build](../scripts/bios.py) |

The RAM cache has 512 direct-mapped lines of 16 bytes. A byte store invalidates the indexed line and waits for DDR completion. The CPU and DDR controller communicate through a request/acknowledge handshake. The [VGA generator](../scripts/vga.py) adds a wait state for CPU requests that arrive while the display owns the bridge. Read the final version under `build/gw-safevga/` after `make prepare`. The base source alone predates these transformations.

## Video

### CGA

The [renderer](../video/cga.sv) mirrors video writes into separate odd/even byte banks. Text modes use 40 or 80 columns, a character ROM, attributes and a cursor. CGA graphics address even and odd scanlines in banks separated by 8192 bytes. S2 cycles color, green, amber and white on the CGA path.

### VGA mode 13h

1. Call INT 10h with AX=0013h. AX=0093h preserves the framebuffer. Other mode requests return control to the original CGA BIOS.
2. Write a palette index at A000h with byte offset `320*y + x`. Each visible frame occupies 64,000 bytes. The color index goes to 3C8h followed by three six-bit components at 3C9h.
3. The [scan engine](../video/vga13.sv) requests 20 aligned bursts per line, each 16 bytes. It fills the alternate bank while the display repeats a source line three times. At 200 lines that is 4,000 reads per frame.
4. Pixels repeat four times horizontally. The 1280 × 600 active image is centered vertically in a 1280 × 720 output. The [monitor](../video/monitor.sv) routes RGB through [TMDS encoding](../rtl/video/tmds.sv) and Gowin output serializers.

The palette starts with RGBI colors, grayscale, a color cube and spare entries. This subset supports direct writes. DAC reads, planar operations, mode identification and a full suite of VGA BIOS drawing services are absent. The machine retains CGA identification. The auxiliary [VGA exercise](../dos/VGA13.ASM) assembles with `nasm -f bin dos/VGA13.ASM -o build/VGA13.COM`. It draws a ramp and verifies memory, then waits for a key on success. This optional DOS executable was assembled separately from the hardware startup test.

## Input, time and sound

Use the Dock OTG connector with its switch at HOST. [Keyboard logic](../usb/keyboard.sv) configures the USB3317 interface before handing low-speed traffic to the adapted [HID host](../usb/hid/core.v). The [translator](../usb/translate.sv) generates press and release codes. The [FIFO](../rtl/keyboard/scan_fifo.sv) feeds the keyboard port and IRQ1. The [motherboard wrapper](../rtl/chipset/xt_io.sv) connects the PIC, PIT and PPI. The [speaker circuit](../rtl/speaker.sv) feeds the Dock audio DAC.

The JTAG debugger UART doubles as a lab interface. This configuration exposes a text-memory mirror and accepts diagnostic key input. Treat the debugger as a trusted local console. Leave it disconnected for standalone use.

## Find the final circuit

The project assembles the target from pinned sources. [board.sh](../scripts/board.sh) stages the board example, CPU, chipset and ROMs. [board.py](../scripts/board.py) replaces the memory tester with the computer. [single.py](../scripts/single.py) inserts the mount checks. [tune.sh](../scripts/tune.sh) adds mode 13h and the CGA cursor fix. The resulting top is `build/gw-safevga/board.sv`, module `ddr3_syn_top`.
