# Sources and acknowledgments

[Home](../README.md) · [Full revision manifest](upstream.txt)

FigTroniX Turbo XT is a KD5VMF hardware integration project. This index distinguishes code fetched at build time from files included here. Each upstream component retains its own terms.

| Project | Contribution and changes |
|---|---|
| [Arcade-IremM92 MiSTer](../third_party/nec33/UPSTREAM.md) | V33-derived NEC processor, [GPLv2](../third_party/nec33/LICENSE). Build scripts adapt declarations for Gowin. The [current XT adapter](../rtl/performance/xt_bus.sv) adds prefetch overlap and aligned code pairs. |
| [Sipeed Tang Primer 20K examples](https://github.com/sipeed/TangPrimer-20K-example/tree/e469df4c0c9c41824f405a8515decf24ef1e8e6f) | DDR3 template, Gowin IP, PLL and PT8211 pin references. Setup fetches the upstream repository locally. The build replaces the example tester and adjusts the PLL. |
| [PCXT MiSTer](https://github.com/spark2k06/PCXT_MiSTer/tree/bd8a78e413eb4f20ddfbff775aedb2c11fb4db8e) | MCL86 sources, microcode, i8088 wrapper and KF timing, interrupt and PPI components. Setup fetches these at the pinned revision. See upstream file notices and the [chipset notice](../rtl/chipset/LICENSE). |
| [MicroCore Labs](https://github.com/MicroCoreLabs/Projects/tree/78f3fb0eb230e014f4a53397d8577c3570681b9d) | Original MCL86 processor work. This build uses the PCXT-maintained implementation. |
| [Sergey Kiselev 8088 BIOS](https://github.com/skiselev/8088_bios/tree/ce2ac99f7622853ade69ae26fdf27fe3c27a9a5d) | XT firmware and font. The local build changes the banner and floppy count. See [BIOS license](../bios/LICENSE). |
| [Tang Primer starter](https://github.com/terenceang/tang-primer-20k-starter/tree/44674c38d9c10a306fe4a5a5ddf9332bad830847) | HDMI clock, pin and serializer starting point. The project adds CGA and DDR3 video paths. [MIT notice](../video/LICENSE). |
| [tang_computer](https://github.com/kami4ka/tang_computer/tree/98dc2ada26bd6f8dccfe4bba9b739342a67c4ff9) | USB3317 initialization and board wiring reference. [MIT notice](../usb/LICENSE). |
| [nand2mario USB HID host](https://github.com/nand2mario/usb_hid_host/tree/678b0137bd32d1ca99fb2d48865f4eb1df712c4e) | Compact host adapted for serial-mode pins and 60 MHz clock enables. [Apache 2.0 license](../usb/hid/LICENSE). |

The earlier FigTroniX-XT88 work supplied bus and chipset wrappers, the option ROM starting point, simulation harnesses and keyboard FIFO. The [official board guide](https://wiki.sipeed.com/hardware/en/tang/tang-primer-20k/primer-20k.html) is the hardware reference.

No blanket license is assigned to original project files. The component notices above cover their respective material. Gowin tools and device IP are subject to vendor terms. DOS and game names identify hardware compatibility tests. Supply your own authorized copies. The cover and diagrams are original SVG artwork.
