#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build tools logs
fetch_repo() {
  local dir=tools/$1 url=$2 rev=$3
  if [[ ! -d $dir/.git ]]; then
    git init -q "$dir"
    git -C "$dir" fetch --depth=1 "$url" "$rev"
    git -C "$dir" checkout -q --detach FETCH_HEAD
  fi
  [[ $(git -C "$dir" rev-parse HEAD) == "$rev" ]]
}
while read -r url rev rest; do
  case $url in
    */TangPrimer-20K-example) fetch_repo examples "$url" "$rev";;
    */PCXT_MiSTer|*/8088_bios) fetch_repo "${url##*/}" "$url" "$rev";;
  esac
done <docs/upstream.txt
