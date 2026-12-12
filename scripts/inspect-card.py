"""Compare a regular whole-card image with the safevga mount checks. Read only."""
from pathlib import Path
import argparse
import json
import struct
import zlib

def require(condition, message):
    if not condition:
        raise SystemExit(message)

def inspect(image):
    require(image.is_file(), "Supply a regular image file. Device nodes are refused.")
    require(image.stat().st_size >= 10469364 * 512, "Image is shorter than partition two")
    with image.open('rb') as stream:
        def read(lba, count=1):
            stream.seek(lba * 512)
            data = stream.read(count * 512)
            require(len(data) == count * 512, f"Short read at {lba}")
            return data

        checks = {'MBR': 0, 'BPB': 6291456, 'VM': 6292096, 'VBR': 6292159}
        crc = {key: zlib.crc32(read(lba)) for key, lba in checks.items()}
        root = read(6292032, 64)
        entries = [root[i:i+32] for i in range(0, len(root), 32)]
        files = [e for e in entries if e[:11] == b'DOS622  IMG' and not e[11] & 0x18]
        require(len(files) == 1, "Expected one regular DOS622.IMG root entry")
        require(struct.unpack_from('<HI', files[0], 26) == (2, 2097152000),
                "Wrong starting cluster or file size")
        for base in (6291520, 6291776):
            fat = read(base, 256)
            for cluster in range(2, 64002):
                link = struct.unpack_from('<H', fat, 2*cluster)[0]
                require(link >= 65528 if cluster == 64001 else link == cluster + 1,
                        f"Broken chain in FAT at LBA {base}, cluster {cluster}")
        expected = json.loads((Path(__file__).resolve().parents[1]/'storage/single.json').read_text())
        print("Root entry and both FAT chains match")
        print(json.dumps(crc, indent=2))
        require(expected == crc, "Boot record CRCs differ from the reference")
        print("Reference metadata matched. File contents and bootability are untested.")

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    inspect(parser.parse_args().image)
