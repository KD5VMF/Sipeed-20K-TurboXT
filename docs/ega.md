# Building the NEC + EGA machine

[Home](../README.md) · [Source credits](credits.md) · [Timing](../results/ega/nec163-timing.txt) · [Checksums](../release/SHA256SUMS)

## Choose your path

| Goal | Command from the repository root |
| --- | --- |
| Extract the tested SRAM file | `make release` |
| Fetch pinned source dependencies | `make setup` |
| Inspect generated HDL, firmware and constraints | `make prepare` |
| Run CPU, chipset and cache simulation | `make test` |
| Synthesize, route and compare against the release | `make build` |
| Recheck an existing route | `make check` |

None of these commands programs a board or accesses a MicroSD card. See the [SRAM procedure](../README.md#run-on-the-dock) to try the release. The archived 8088 scripts are still part of the generation pipeline. Calling scripts/build.sh directly selects the earlier machine.

## Prepare the card

1. Save a verified backup of your DOS image and card. Use a spare SDHC card with 512-byte sectors, an MBR and a primary FAT16 or FAT32 volume. Use one unambiguous image on the card. Avoid exFAT, GPT and logical partitions.
2. Supply a **raw hard disk image** with licensed boot files. A typical layout is a bootable MBR, an active DOS FAT16 partition, a valid boot sector and installed DOS system files. The card's filesystem and the DOS partition inside the image are separate. A FAT32 card can hold a DOS FAT16 image.
3. Copy the file to the top level as **DOS622.IMG**. Renaming a dynamic VHD, ISO or archive does not convert it. The mapper accepts sector-aligned files from 32 KiB through 2 GiB, subject to the BIOS geometry limits. Prefer an existing known-good DOS 6.22 disk. CHS geometry must agree with the boot record and fit within 1,024 cylinders, 255 heads and 63 sectors per track.
4. Safely eject, insert with the Dock off and power up. Wait for `mounted` and the DOS prompt. Try `VER` and `DIR`. For a write test use a disposable copy and a new filename. Close files and wait for activity to stop before reset. Check the file after restarting.

The [mapper](../rtl/storage/findimg.sv) walks the chain and records up to 128 contiguous runs. It checks mirrored FAT sectors when a second copy exists. Writes require a writable directory entry and a mapped guest sector after the DOS boot sector, inside both the partition and file. This controller is unsuitable for repartitioning or formatting. It retains an additional exclusion for the original dual-system card. Do not assume other layouts protect unrelated data.

| Boot message | First checks |
| --- | --- |
| Not found | Confirm the root directory, short filename and FAT volume. Check for doubled extensions. |
| Invalid chain, size or FAT copies | Inspect a backup on the host. Copy a verified image to a less fragmented spare card. |
| Invalid boot record or CHS | Check for a raw image, boot signature, DOS partition bounds and BIOS geometry. |
| SD read error or timeout | Power down, reseat the card and try a known-good SDHC card. |

## Source build on Ubuntu

The reference host used Ubuntu 24.04 x86-64, Gowin Education V1.9.11.03 (81398) and openFPGALoader 0.12.0. Run in a fresh clone.

```sh
sudo apt install git make g++ python3 nasm xxd iverilog verilator libfreetype6
make setup
make test
```

Setup fetches the pinned Sipeed examples, PCXT MiSTer and Sergey Kiselev BIOS. The NEC RTL and its GPLv2 license are included. Simulation uses Icarus and Verilator. The [regression log](../results/ega/qualified-regression.txt) includes native instructions, interrupt delivery, speaker, plane stores and bootstrap. The [cache benchmark](../results/ega/qualified.log) uses a separate delayed-memory model.

Install [Gowin EDA](https://www.gowinsemi.com/en/support/download_eda/) under its terms. The wrapper expects tools/gowin/IDE/bin/gw_sh. Adapt the example path to your installation.

```sh
ln -s /opt/Gowin tools/gowin
make build
```

The final work directory is **build/gw-nec163**. Inspect board.sv, board.tcl, src/ddr3.cst and src/ddr3.sdc there. Gowin writes runlog and impl/pnr/board.fs. Preparation preserves an existing nec163 directory under build/previous-nec163.*. Run targets sequentially in a clean tree. Never edit generated HDL as a permanent change.

The build generates the baseline XT, applies FAT discovery and EGA services, swaps in the NEC CPU, and installs the [prefetch adapter](../rtl/performance/xt_bus.sv). Aligned code fetches can obtain both bytes from one cache line or BIOS word. I/O stays byte-wide. The base BIOS retains its AAD identification test. The 2 KiB option ROM includes the [EGA services](../bios/ega.inc) and [diagnostics](../bios/ega_test.inc).

Check compares configuration bytes after removing Gowin comment headers. A changed payload or timing failure needs independent qualification. Review the timing report even on success. The reference pixel margin was 0.013 ns at the tightened 13.2 ns constraint. The actual pixel clock is 74.25 MHz. DDR x1 margin was 0.125 ns. Gowin warned of generic routing on ULPI (PR1014). Test the physical keyboard on your own build.

## Display internals


| INT 10h mode | Pixels | Plane pitch | HDMI replication |
|---|---|---|---|
| 0Dh | 320 × 200 | 40 bytes | 4 × 3 |
| 0Eh | 640 × 200 | 80 bytes | 2 × 3 |
| 10h | 640 × 350 | 80 bytes | 2 × 2 |

A000h hosts four 64 KiB planes. Each EGA byte offset addresses an interleaved 32-bit word at DDR byte address C0000h plus four times the offset. This is a private physical mapping. The CPU still sees the BIOS ROM in the upper memory region. Plane masks select the DDR write lanes. Read latches change only on CPU planar reads. The design supports graphics write modes 0–3, both read modes, rotate and logical operations, set/reset, color compare, map masks, palette programming, display start and stride. A posted store invalidates the corresponding cache entry, and cache hits may proceed during outstanding DDR operations.

The BIOS handles mode changes, page selection, pixel reads and writes, palette updates, cursor and basic ASCII output. CGA and the previous packed mode 13h path remain available. This is a subset of EGA. Line compare, fine pixel panning, programmable scan timing, full font services and 8080-mode programs are outside the implemented feature set. Some smooth-scrolling games can consequently scroll in steps. The retrace input is synthesized.

