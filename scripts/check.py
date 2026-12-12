from pathlib import Path
import hashlib
file=Path('build/gw-safevga/impl/pnr/board.fs')
payload=b''.join(int(s,2).to_bytes(len(s)//8,'big') for s in file.read_bytes().splitlines() if s and not s.startswith(b'//'))
digest=hashlib.sha256(payload).hexdigest()
print(file,len(payload),digest)
if digest!='c93559c952cbd0e19649e331ddc86f0eaf6176ec1e8a9f7acb3d9f964bb0528b':
 raise SystemExit('Configuration differs from the reference. Qualify separately before use.')
