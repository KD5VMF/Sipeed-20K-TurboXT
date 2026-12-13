"""Verify the shipped file or compare a local route without programming."""
from pathlib import Path
import hashlib, lzma, sys

def require(ok, reason):
    if not ok:
        raise SystemExit(reason)

def digest(data):
    return hashlib.sha256(data).hexdigest()

def payload(data):
    return b''.join(int(row, 2).to_bytes(len(row)//8, 'big')
                    for row in data.splitlines() if row and not row.startswith(b'//'))

archive = Path('release/nec163.fs.xz')
target = Path('build/nec163.fs')
sums = {Path(path): sha for sha, path in
        (line.split() for line in Path('release/SHA256SUMS').read_text().splitlines())}
packed = archive.read_bytes()
require(digest(packed) == sums[archive], 'Compressed file checksum mismatch')
reference = lzma.decompress(packed)
require(digest(reference) == sums[target], 'Bitstream checksum mismatch')
if sys.argv[1:] == ['unpack']:
    target.parent.mkdir(exist_ok=True)
    if not target.exists():
        with target.open('xb') as f:
            f.write(reference)
    require(target.read_bytes() == reference, 'Existing build/nec163.fs differs. Move it aside first.')
    print(digest(reference), target)
elif sys.argv[1:] == ['check']:
    built = Path('build/gw-nec163/impl/pnr/board.fs').read_bytes()
    require(payload(built) == payload(reference), 'Different configuration. Qualify independently.')
    print('Matched configuration bytes', len(payload(reference)), digest(payload(reference)))
else:
    raise SystemExit('Use unpack or check')
