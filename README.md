<div align="center">

**KD5VMF　/　FPGA COMPUTER SERIES　·　BUILD 163**

# FigTroniX Turbo XT

**NEC native mode　·　256 KiB EGA　·　MS-DOS 6.22**

[Run on the Dock](#run-on-the-dock)　·　[Build from source](docs/ega.md)　·　[Disk guide](docs/ega.md#prepare-the-card)　·　[Bench results](#on-the-bench)　·　[Credits](docs/credits.md)

<img src="results/ega/nec163-keen-map.png" width="86%" alt="HDMI capture of Commander Keen 6 on the physical Tang Primer 20K Dock">

*Commander Keen 6 on the Tang Primer 20K Dock. Captured from the HDMI output during SRAM qualification.*

</div>

This standalone XT runs x86 instructions in the FPGA. It boots your own DOS disk image from MicroSD and drives a 720p display. The latest build pairs a V33-derived CPU with the original 8-bit XT bus, 640 KiB of conventional memory and four EGA planes in DDR3.

| Power-on screen after flash reload | Game detects EGA on the same build |
| --- | --- |
| ![DOS 6.22 prompt and EGA option ROM](results/ega/fastflash163-dos.png) | ![Keen 6 video and sound detection](results/ega/nec163-keen-start.png) |

**Why does POST still say 80×25?** That's the DOS text grid. Look below the memory count for **FigTroniX EGA　256 KB DDR3　16 colors　640x350**. A game can switch to any of the three tested planar modes.

## Run on the Dock

1. Use a **Sipeed Tang Primer 20K with Dock**, GW2A-LV18PG256C8/I7. Connect HDMI and a low-speed USB keyboard with OTG in HOST mode. Use the programming USB port for JTAG.
2. With power off, insert a [backed-up FAT16 or FAT32 card](docs/ega.md#prepare-the-card) containing a bootable raw **DOS622.IMG** in its root. DOS and games are supplied by the owner.
3. Download and check the [tested FPGA configuration](release/nec163.fs.xz) using the commands below. No Gowin installation is needed for this path.

```sh
git clone https://github.com/KD5VMF/Sipeed-20K-TurboXT.git
cd Sipeed-20K-TurboXT
make release
sha256sum -c release/SHA256SUMS
lsusb
openFPGALoader -b tangprimer20k --detect
```

> [!WARNING]
> Confirm one target programmer and one Gowin GW2A(R)-18(C) device, ID **0x081b**. Stop on a mismatch. Save active work first. SRAM loading resets the running computer. DOS can write to the disk image.

```sh
openFPGALoader -b tangprimer20k -m build/nec163.fs
```

The configuration is temporary. Power cycling restores the existing flash build. This repository does not write configuration flash automatically.

## Color and diagnostics

Tap **S2** after boot to cycle through green, amber, white and full color. Hold S2 during option ROM startup to request the test patterns. Green lettering means the BIOS read the pixel it wrote. Red indicates a mismatch. Release the button to continue booting.

| 0Dh · 320 × 200 | 0Eh · 640 × 200 | 10h · 640 × 350 |
| --- | --- | --- |
| ![320 wide](results/ega/05.png) | ![640 wide](results/ega/12.png) | ![350 lines](results/ega/21.png) |

The board also supports text, CGA and a limited mode 13h path. The EGA implementation covers a subset of registers and BIOS services. Software that depends on exact raster timing may behave differently.

## On the bench

| Check | Measured result |
| --- | --- |
| [DOS startup](results/ega/nec163-repeat.txt) | Prompt in 5.429 s from UART monitor start on one normal SRAM run |
| [HDMI](results/ega/nec163-frames.txt) | All 16 colors and a green readback marker in three modes |
| [Keen 6](results/ega/nec163-keen-move.png) | Started a game and moved on the map using debugger keyboard injection |
| [Simulation](results/ega/cache.log) | Same 168 primes in 694,620 ticks, down from 998,932 with the earlier NEC adapter |
| [Source rebuild](results/ega/rebuild.txt) | All 907,418 configuration bytes matched after removing comment headers |
| [Gowin timing](results/ega/nec163-timing.txt) | Zero setup and hold violations. 19,046 of 20,736 logic cells and 39 of 46 BSRAMs |
| [Configuration flash](results/ega/installed.txt) | Entire 8 MiB read back and verified, followed by [JTAG reload and VER](results/ega/fastflash163.txt) |

The system clock is **39.825 MHz**. Two phases allow up to 19.9125 million phase pairs per second before stalls. The BIOS detects NEC instructions and prints V20. The core has V33-derived timing and lacks 8080 emulation. The simulated tick reduction is workload-specific. Game FPS and physical OTG typing were not measured in this qualification.

### Explore the design

[CPU adapter](rtl/performance/xt_bus.sv) · [Planar graphics](rtl/ega/planar.sv) · [EGA BIOS](bios/ega.inc) · [FAT image mapper](rtl/storage/findimg.sv) · [Build and test guide](docs/ega.md)

The earlier MCL86 machine remains available in the [8088 archive](https://github.com/KD5VMF/Sipeed-20K-TurboXT/tree/1876b4e8c815f43a595aed69e28628c4b16215b6). Its fixed disk layout and clock settings belong to that revision.
