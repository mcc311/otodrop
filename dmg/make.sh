#!/bin/bash
# Packs the app in a DMG whose window shows where to drag it: dmg/make.sh <app> <dmg>
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sips -s format png dmg/background.svg --out "$work/back.png" >/dev/null
sed '1s/width="640" height="400"/width="1280" height="800"/' dmg/background.svg > "$work/large.svg"
sips -s format png "$work/large.svg" --out "$work/back@2x.png" >/dev/null
tiffutil -cathidpicheck "$work/back.png" "$work/back@2x.png" -out "$work/back.tiff" 2>/dev/null
uvx --quiet --from dmgbuild==1.6.5 dmgbuild -s dmg/window.py -D app="$1" -D background="$work/back.tiff" OtoDrop "$2"
