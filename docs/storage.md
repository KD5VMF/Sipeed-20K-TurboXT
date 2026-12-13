> **8088 archive** · For the current NEC build use the [EGA guide](ega.md). The instructions and measurements below apply to the [original checkout](https://github.com/KD5VMF/Sipeed-20K-TurboXT/tree/1876b4e8c815f43a595aed69e28628c4b16215b6).

# One DOS disk, two layers of FAT

[Home](../README.md) · [Build](build.md) · [Implementation](../rtl/storage/single.inc)

The tested MicroSD had a first partition with existing files. A separate second partition held a contiguous **DOS622.IMG**. DOS sees the partition inside that image as C:. It cannot browse the outer FAT16 filesystem through the XT disk interface.

```text
MicroSD
├── Partition 1    Original files preserved
└── Partition 2    FAT16, 32 KiB clusters
    └── DOS622.IMG    Raw disk, 4,096,000 sectors
        ├── Master boot record
        └── DOS partition → C:\
```

## Reference geometry

All LBAs below are absolute 512-byte sectors on the card. Endpoints are inclusive.

| Range | Contents |
|---|---|
| 0 | Card partition table |
| 6,291,456 – 10,469,363 | Second partition including FAT16 metadata |
| 6,291,520 – 6,292,031 | Two 256-sector FATs |
| 6,292,032 – 6,292,095 | Root directory |
| 6,292,096 – 10,388,095 | DOS622.IMG, exactly 2,097,152,000 bytes |
| 6,292,159 | DOS partition boot record within the image |
| 6,292,160 – 10,384,575 | Permitted physical write window |

The original fixed VHD had a 512-byte footer. The raw copy retained the 4,096,000 data sectors, with startup files adapted for DOS 6.22. The filename alone did not establish DOS compatibility. A dynamic VHD requires format-aware conversion. Never trim an arbitrary disk file on the assumption it is fixed-size.

## Check a backup without modifying it

Use a **regular file** containing a full backup of the card. The script rejects device nodes and opens the image read-only.

```sh
python3 scripts/inspect-card.py /path/to/whole-card.img
```

The checker looks for a regular root entry at cluster 2, confirms the size and walks all 64,000 entries in both FAT chains. It then compares four CRC32 values with [single.json](../storage/single.json). Matching metadata cannot establish file integrity, actual bootability or licensing.

## Porting to your own card

1. Work on a backup or a new offline image. Keep the original media disconnected. Use your own licensed, 8088-compatible boot system and command interpreter.
2. Check the outer partition, both FATs, root location, contiguous file placement and inner geometry independently. DOS sees 1,015 cylinders, 64 heads and 63 sectors per track. The raw container extends beyond the BIOS geometry.
3. If the layout is different, update the [mount state machine](../rtl/storage/single.inc), [address and write bounds](../scripts/single.py), [image checker](../scripts/inspect-card.py) and BIOS geometry together. Verify the partition table and boot sectors before recording new CRCs. Blindly replacing CRCs can direct writes to unrelated data.
4. Rebuild, inspect the generated RTL and qualify the new profile separately. Begin with disposable media. Verify a known file across reset before trusting any new disk.

The profile is deliberately specific. There is no general-purpose FAT file browser, image picker or automatic card formatter. A fragmented or relocated file fails the checks. The SD write path uses CMD24, CRC16, busy completion, CMD13 and readback. Orange LED5 stretches activity for visibility and blinks on a latched error. Never remove media while the machine is writing.
