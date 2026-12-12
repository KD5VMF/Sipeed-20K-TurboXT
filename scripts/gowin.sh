#!/bin/bash
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
export LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libfreetype.so.6
export QT_QPA_PLATFORM=offscreen
exec "$root/tools/gowin/IDE/bin/gw_sh" "$@"
