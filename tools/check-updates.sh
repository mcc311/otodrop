#!/bin/bash
# Lists newer versions of the tools that ship inside the app. yt-dlp isn't here: the app updates it by itself.
set -euo pipefail
cd "$(dirname "$0")/.."
value() { sed -nE "s/^(.* )?$1=([0-9.]+).*/\2/p" "$2" | head -1; }
newest() { grep -oE "$1" | grep -oE '[0-9]+(\.[0-9]+)+' | sort -V | tail -1; }
report() {   # name, current version, newest version, link
  [ -n "$2" ] && [ -n "$3" ] || { echo "Couldn't read the version of $1" >&2; exit 1; }
  [ "$(printf '%s\n' "$2" "$3" | sort -V | tail -1)" = "$2" ] || echo "- $1 $2 → $3 ($4)"
}

PYTHON="$(value PYTHON tools/build.sh)"
FFMPEG_NEW="$(curl -fsSL https://ffmpeg.org/releases/ | newest 'ffmpeg-[0-9.]+\.tar\.xz"')"
LAME_NEW="$(curl -fsSL 'https://sourceforge.net/projects/lame/rss?path=/lame' | newest 'lame-[0-9.]+\.tar\.gz')"
PYTHON_NEW="$(curl -fsSL https://github.com/astral-sh/python-build-standalone/releases/latest/download/SHA256SUMS | newest "cpython-${PYTHON%.*}\.[0-9]+\+")"

report FFmpeg "$(value FFMPEG ffmpeg/build.sh)" "$FFMPEG_NEW" https://ffmpeg.org/security.html
report LAME "$(value LAME ffmpeg/build.sh)" "$LAME_NEW" https://lame.sourceforge.io
report Python "$PYTHON" "$PYTHON_NEW" https://docs.python.org/3/whatsnew/changelog.html
