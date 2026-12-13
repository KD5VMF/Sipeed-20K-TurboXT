> **8088 archive** · For the current NEC build use the [EGA guide](ega.md). The instructions and measurements below apply to the [original checkout](https://github.com/KD5VMF/Sipeed-20K-TurboXT/tree/1876b4e8c815f43a595aed69e28628c4b16215b6).

# From blank screen to Blockout

[Home](../README.md) · [Hardware map](hardware.md) · [Raw test summaries](../results/)

## Why Blockout went dark

The DOS command returned no visible sign of progress. Yet the FPGA's instruction pointer was moving, the disk was serving sectors, and the game eventually wrote its main menu to text memory. Was the CPU stuck?

A temporary instrumented SRAM design sampled the BIOS mode byte, display registers, CGA memory and write counters. The BIOS mode was **10h**. Writes to the EGA window at A000h kept climbing. The CGA framebuffer stayed empty.

The game's adapter probe selects cursor register 15 at 3D4h, saves its value, writes 5Ah at 3D5h and reads it back. The display already accepted cursor writes. The missing part was the return value. When the probe read an open bus, it took the EGA path.

| Trial | What the FPGA showed |
|---|---|
| Original BL | EGA 10h, writes to A000h and blank CGA graphics |
| BL C | CGA 04h and changing graphics, confirming the renderer worked |
| BL after [cursor fix](../scripts/cgafix.py) | CGA 04h selected automatically |
| Start Game and level selection | 139 distinct sampled write counts during gameplay |

The fix implements the cursor register read path. It leaves the game executable untouched. To reproduce with your own copy, change to the game directory and start BL.

```dos
CD \GAMES\BLOCKOUT
BL
```

Press Enter on Start Game and again on the starting level. The release trial took about 36 seconds from command echo to the main menu. Space made little difference. The 139 observations are samples of a write counter, not a frame rate.

## A second problem in DDR3

With a new video reader sharing the bridge, a CPU store could arrive during a scan burst. The original single-client cache could launch the store before the bridge became available. The revised logic saves the transaction and waits. The [contention regression](../tests/cache_busy.sv) exercises 120 transactions with waits from 1 to 60 cycles. The [scan test](../tests/vga13.sv) checks burst order, palette changes and pixel repetition.

An experimental faster bus produced intermittent DOS command-interpreter errors. It was dropped. The release uses the previously qualified CPU configuration with the contention fix.

## What was verified

| Method | Observation |
|---|---|
| RTL simulation | [CPU, timer, interrupt, video, cache, SD and keyboard checks](../results/simulation.txt) |
| Gowin place-and-route | [Zero setup and hold violations](../results/timing.txt). The tightest reported period margin was 0.009 ns. |
| Instrumented FPGA | [CGA trace summary](../results/block.txt) after two keyboard selections. A separate build sampled CGA RAM during blanking. |
| Release FPGA | Three SRAM boots passed the red-frame check and reached DOS. The text mirror captured the menu and starting-level selector. |
| Flash | [Two matching pre-install reads, per-page verification and a complete independent read](../results/flash-verify.txt) |
| JTAG reload | [DOS prompt](../results/startup.txt), [memory count](../results/mem.txt) and successful read of an earlier saved file |

The VGA startup test writes 64,000 bytes to DDR3 and checks a full red frame before TMDS encoding. UART evidence reflects board state. The external capture path did not provide a usable HDMI recording. Automated key events entered through the debugger. Physical USB keyboard coverage, monitor appearance, prolonged operation and cold start need separate confirmation.

## Reproducing a problem

Include board and Dock revision, tool version, payload hash, keyboard model, startup marker, last visible text and whether the run followed an SRAM load or a cold boot. For storage issues include the stage of failure and geometry. Keep personal disk contents and raw UART dumps private.
