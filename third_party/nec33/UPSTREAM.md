# Native NEC execution core

Copied from [Arcade-IremM92_MiSTer](https://github.com/MiSTer-devel/Arcade-IremM92_MiSTer/tree/68a4683e237eafca02e3df56dd84bacc255fba55/rtl/nec_core) at 68a4683e237eafca02e3df56dd84bacc255fba55. The repository GPLv2 license accompanies the unmodified processor RTL. The build adjusts SystemVerilog output declarations and the default net type in the generated work directory. The custom 8-bit bus adapter is in rtl/nec.

The core implements native x86 and NEC extensions. The V33 execution engine has different timing, a different prefetch queue and no V20 8080 emulation mode. The original XT BIOS uses AAD with a non-decimal operand to identify NEC processors. This test runs unmodified.
