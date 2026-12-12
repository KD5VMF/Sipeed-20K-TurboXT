<p align="center">
  <img src="docs/art/cover.svg" width="100%" alt="FigTroniX Turbo XT, a retro 8088 computer on the Sipeed Tang Primer 20K Dock. Original illustration." />
</p>

<div align="center">

**[Build it](docs/build.md)　·　[Explore the hardware](docs/hardware.md)　·　[Storage guide](docs/storage.md)　·　[Read the lab notes](docs/lab.md)　·　[Credits](docs/credits.md)**

</div>

# FigTroniX Turbo XT

Plug a keyboard into the Dock, connect an HDMI monitor and power up. The FPGA tests memory, brings up the display, checks the MicroSD card and hands control to an **8088-compatible processor running MS-DOS 6.22**. Once configured, the computer runs independently of the development PC.

I built this computer around the **Sipeed Tang Primer 20K**. Its MCL86 core executes x86 instructions in hardware. An 8-bit data bus, a 20-bit address space and the familiar XT peripheral chips connect software from the floppy era to DDR3, USB and HDMI.

> [!IMPORTANT]
> **This is the source release for one working machine.** The build reproduces the tested FPGA configuration. Booting DOS requires your own licensed files and a [matching disk layout](docs/storage.md). Copying a VHD onto an arbitrary card will fail the mount checks. This repository contains no commercial DOS or game binaries.

## From reset to the prompt

The following text came from the physical board's video memory after it reloaded from configuration flash. The cover is an illustration.

```text
FigTroniX Turbo XT
C: DOS622.IMG

MS-DOS Version 6.22

Type MENU for help.
C:\>
```

| On the bench | Result | Evidence |
|---|---|---|
| 8088 CPU and DOS | 640 KiB conventional, 576 KiB free at the prompt | [MEM output](results/mem.txt) |
| Storage | One writable C: drive backed by a 2,000 MiB raw image | [Layout and safeguards](docs/storage.md) |
| Blockout | Automatic CGA selection, main menu, starting level and changing game graphics | [Hardware trace summary](results/block.txt) |
| VGA mode 13h | 320 × 200, 256 indexed colors, DDR3 framebuffer | [Scanout design](docs/hardware.md#video) |
| Rebuild | 907,418 configuration bytes matched | [Payload digest](results/replay.txt) |
| Installation | All 8,388,608 flash bytes verified, followed by a successful JTAG reload | [SPI readback](results/flash-verify.txt) · [DOS prompt](results/startup.txt) |

## Inside the machine

![Functional map of the CPU, peripheral chips, USB keyboard, DDR3, video and MicroSD](docs/art/system.svg)

The CPU core runs at **49.78125 MHz** with a **12 MHz bus reference** and an 8 KiB cache. Instruction delays are accelerated. Neither frequency is a measured 8088 performance rating. The timer, video scan and USB clocks have their own timing requirements.

| Interface | What the machine implements |
|---|---|
| Processor | MCL86 in 8088 mode, byte transfers and a 1 MiB address space |
| Motherboard | 8259 interrupt controller, 8253 timer, 8255 peripheral interface and PC speaker through PT8211 |
| Display | 40/80-column text, 320 × 200 and 640 × 200 CGA graphics, limited VGA 13h, 1280 × 720 digital output |
| Keyboard | Low-speed USB HID via USB3317, XT scan translation, key repeat and IRQ1 |
| Firmware | Customized 16 KiB XT BIOS and a 2 KiB extension for INT 13h and mode 13h |
| Controls | S2 cycles CGA, green, amber and white. Orange LED5 indicates disk activity |

### Why DDR3 matters

![Post-route utilization, 8262 logic units, 4677 flip-flops, 44 block RAMs and two PLLs](docs/art/route.svg)

With just two block RAMs left, the most interesting design choice is where each pixel lives. CGA has a 16 KiB on-chip mirror. VGA keeps 64,000 bytes in DDR3 and feeds the monitor from two alternating line buffers. The cache holds a CPU request if video is already reading a burst. [Follow a scanline through the design →](docs/hardware.md#video)

## Build and test

On Linux with the [prerequisites](docs/build.md) installed, run these commands from the project root.

```sh
make setup      # Fetch three pinned source repositories
make test       # CPU, interrupts, cache, keyboard, graphics and disk tests
make build      # Gowin synthesis, place-and-route, timing and payload comparison
```

The output is `build/gw-safevga/impl/pnr/board.fs`. The commands above leave JTAG, flash and removable media untouched. Start with [volatile programming](docs/build.md#volatile-hardware-test) on the correct Dock.

## The Blockout mystery

A game appeared to hang while the processor kept running. The trace showed writes to A000h, but the CGA renderer was watching B800h. A single missing cursor-register readback had persuaded the game to select EGA. [Read the debugging story →](docs/lab.md#why-blockout-went-dark)

## Known limits

- VGA support covers linear mode 13h with palette writes. Planar EGA, Mode X and a complete VGA BIOS remain open work.
- The tested CPU settings favor reliable DOS startup. Blockout takes about 36 seconds to reach its menu.
- This build targets a low-speed keyboard and one fixed card profile. General USB support, full XT DMA compatibility and arbitrary FAT file placement are outside the tested configuration.
- The release passed SRAM boots and reload from flash. A physical cold power-cycle, long-duration run and independent HDMI capture remain unverified for this build.

---

**KD5VMF** · [More FPGA projects](https://github.com/KD5VMF?tab=repositories) · [Source revisions and licenses](docs/credits.md) · [Report a reproducible problem](https://github.com/KD5VMF/Sipeed-20K-TurboXT/issues)
