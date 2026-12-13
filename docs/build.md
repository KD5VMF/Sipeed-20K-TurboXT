> **8088 archive** · For the current NEC build use the [EGA guide](ega.md). The instructions and measurements below apply to the [original checkout](https://github.com/KD5VMF/Sipeed-20K-TurboXT/tree/1876b4e8c815f43a595aed69e28628c4b16215b6).

# Building Turbo XT

[Home](../README.md) · [Card requirements](storage.md) · [Validation](lab.md)

## Target and workbench

Use a Sipeed Tang Primer 20K core module with the Dock extension. The tested FPGA is a GW2A-LV18PG256C8/I7. The Nano 20K and Primer 25K have different pin maps. The Dock needs its enable controls set for operation, a monitor accepting 720p and a low-speed USB HID keyboard connected to OTG in HOST mode.

The reference environment was x86-64 Ubuntu 24.04, Gowin Education V1.9.11.03 and openFPGALoader 0.12.0. Install the tools you need under their applicable licenses. Simulation does not need Gowin.

```sh
sudo apt install git make g++ python3 nasm xxd iverilog verilator libfreetype6
git clone https://github.com/KD5VMF/Sipeed-20K-TurboXT.git
cd Sipeed-20K-TurboXT
make setup
make test
```

The setup script downloads pinned Git revisions of the board examples, PCXT MiSTer and the 8088 BIOS. It checks HEAD on subsequent runs. Keep those checkouts clean. The [source manifest](upstream.txt) includes additional projects consulted during development.

## Build stages

| Command | What it does |
|---|---|
| `make prepare` | Assemble BIOS, font and option ROM, import the DDR3 example and generate RTL in build/gw-safevga |
| `make test` | Prepare the design, run Icarus and Verilator, and report individual PASS lines |
| `make build` | Prepare, synthesize and route, check timing and compare the configuration payload |
| `make check` | Check a previously routed candidate without rebuilding |

For synthesis, install [Gowin EDA](https://www.gowinsemi.com/en/support/download_eda/) separately. The wrapper expects `tools/gowin/IDE/bin/gw_sh`. If your installation lives elsewhere, link the installation directory containing IDE into the tools directory, for example `ln -s /opt/Gowin tools/gowin`. The wrapper sets Qt offscreen mode and preloads the Ubuntu system FreeType library for this process.

Run `make build` and inspect these outputs.

- `build/gw-safevga/runlog` contains the full tool log.
- `build/gw-safevga/src/ddr3.cst` and `ddr3.sdc` contain the assembled board pins and clocks.
- `build/gw-safevga/impl/pnr/board_tr_content.html` contains the timing report.
- `build/gw-safevga/impl/pnr/board.fs` is the SRAM candidate.

The reference payload SHA-256 is in [replay.txt](../results/replay.txt). The comparison strips Gowin comment headers and hashes the binary configuration. A different tool version can produce another route. An unmatched digest requires separate validation. If changing revisions, use a clean checkout to avoid stale generated files. Run make targets sequentially because preparation shares generated files.

## Volatile hardware test

1. Confirm board model, Dock revision, wiring and power. Disconnect unrelated JTAG adapters. Start with the MicroSD removed. A missing disk is expected at this stage.
2. Check `openFPGALoader --list-boards`, `lsusb` and `openFPGALoader -b tangprimer20k --detect`. The reference had one GW2A(R)-18(C) with ID 0x081b. Stop if the chain or hardware differs.
3. Once you have positively identified the device and checked the build, use the SRAM-only command below. Loading it resets the running machine.

```sh
openFPGALoader -b tangprimer20k -m build/gw-safevga/impl/pnr/board.fs
```

Watch for a conventional RAM count of 640 KiB and a brief red VGA test. V+ means a complete red digital frame was observed before the HDMI encoder. V! means timeout. The disk stage requires [matching media](storage.md). Power down before inserting a card. An SRAM load disappears when power is removed, so repeat the volatile load with the prepared card installed.

**Recovery** — Exit running programs and wait for the disk indicator to settle. Power cycling restores the configuration already in flash. This repository deliberately omits the development machine's flash writer, programmer-specific backups and automatic media provisioning. Preserve your original flash before considering permanent installation.
