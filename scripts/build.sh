#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/board.sh
scripts/tune.sh safevga
if [[ ${1:-} == --prepare ]];then exit 0; fi
(cd build/gw-safevga && ../../scripts/gowin.sh board.tcl >runlog 2>&1)
python3 scripts/timing.py safevga
python3 scripts/check.py
