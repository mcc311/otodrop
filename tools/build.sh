#!/bin/bash
# Collects everything OtoDrop runs in tools/out: ffmpeg, a small Python, yt-dlp and the JavaScript helper (Apple silicon + Intel).
set -euo pipefail
cd "$(dirname "$0")"
PYTHON=3.13.18 PYTHON_RELEASE=20261215
SHA_arm64=d48c41b0e03bb060c3a87e18b00e4b1947671fb0286fa6c9066e1637f40c82c8
SHA_x86_64=f42a1c210e73a27dcbecb5bafc0ef6733b5d9f2606c73fc714ecef3e3428cfc0
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p src "$WORK/out/python/bin" "$WORK/out/python/lib/python3.13/lib-dynload"
OUT="$WORK/out"
check() { echo "$2  $1" | shasum -a 256 -c --quiet; }

# ffmpeg
[ -x ../ffmpeg/out/ffmpeg ] && [ -x ../ffmpeg/out/ffprobe ] || ../ffmpeg/build.sh
cp ../ffmpeg/out/ffmpeg ../ffmpeg/out/ffprobe "$OUT/"

# JavaScript helper
for ARCH in arm64 x86_64; do swiftc -O -target "$ARCH-apple-macosx14.0" javascript.swift -o "$WORK/javascript-$ARCH"; done
lipo -create "$WORK"/javascript-* -output "$OUT/javascript"

# Python, without the parts yt-dlp doesn't use
for ARCH in arm64 x86_64; do
  FILE="src/python-$PYTHON-$ARCH.tar.gz" SHA="SHA_$ARCH"
  [ -f "$FILE" ] || curl -fsSL -o "$FILE" "https://github.com/astral-sh/python-build-standalone/releases/download/$PYTHON_RELEASE/cpython-$PYTHON%2B$PYTHON_RELEASE-${ARCH/arm64/aarch64}-apple-darwin-install_only_stripped.tar.gz"
  check "$FILE" "${!SHA}"
  mkdir "$WORK/$ARCH"
  tar xzf "$FILE" -C "$WORK/$ARCH" --strip-components 1
done
lipo -create "$WORK"/{arm64,x86_64}/bin/python3.13 -output "$OUT/python/bin/python3"
LIB="$WORK/arm64/lib/python3.13"
UNUSED='tkinter|curses|xx|lsprof|dbm|codecs_|multibytecodec|sqlite|readline|interp|statistics|elementtree'
for FILE in "$LIB"/lib-dynload/*.so; do
  NAME="$(basename "$FILE")"
  [[ "$NAME" =~ $UNUSED ]] || lipo -create "$FILE" "$WORK/x86_64/lib/python3.13/lib-dynload/$NAME" -output "$OUT/python/lib/python3.13/lib-dynload/$NAME"
done
"$WORK/arm64/bin/python3.13" -I -m compileall -q -b --invalidation-mode unchecked-hash "$LIB"
SKIP=(test idlelib tkinter turtledemo turtle.pyc ensurepip pydoc_data site-packages venv sqlite3 curses dbm unittest _pyrepl wsgiref lib-dynload __pycache__)
(cd "$LIB" && zip -q -9 -r "$OUT/python/lib/python313.zip" . -i '*.pyc' -x "${SKIP[@]/%/*}" '*/__pycache__/*')
cp "$LIB/os.pyc" "$OUT/python/lib/python3.13/"   # Python looks for this file to find its library

# yt-dlp: the latest official release. The app looks for newer ones by itself.
VERSION="$(basename "$(curl -fsSIL -o /dev/null -w '%{url_effective}' https://github.com/yt-dlp/yt-dlp/releases/latest)")"
RELEASE="https://github.com/yt-dlp/yt-dlp/releases/download/$VERSION"
curl -fsSL -o "$OUT/yt-dlp-$VERSION" "$RELEASE/yt-dlp"
check "$OUT/yt-dlp-$VERSION" "$(curl -fsSL "$RELEASE/SHA2-256SUMS" | awk '$2 == "yt-dlp" { print $1 }')"

[ "$("$OUT/python/bin/python3" -I -B "$OUT/yt-dlp-$VERSION" --ignore-config --version)" = "$VERSION" ]
rm -rf out
mv "$OUT" out
du -sh out
