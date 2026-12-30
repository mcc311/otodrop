#!/bin/bash
# Builds the small universal ffmpeg and ffprobe that ship inside OtoDrop.app.
# LGPL only (no --enable-gpl / --enable-nonfree), with just the parts OtoDrop needs and no network access.
set -euo pipefail
cd "$(dirname "$0")"
FFMPEG=9.1
FFMPEG_SHA=1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433
LAME=4.1
LAME_SHA=9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11
JOBS=$(( $(sysctl -n hw.ncpu) / 2 ))
mkdir -p src out
WORK="$(mktemp -d)"   # ffmpeg can't be built in a path with spaces
trap 'rm -rf "$WORK"' EXIT

fetch() { # url sha256
  local f="src/${1##*/}"
  [ -f "$f" ] || curl -fL --retry 3 -sS -o "$f" "$1"
  echo "$2  $f" | shasum -a 256 -c - >/dev/null
}
fetch "https://ffmpeg.org/releases/ffmpeg-$FFMPEG.tar.xz" "$FFMPEG_SHA"
fetch "https://downloads.sourceforge.net/project/lame/lame/$LAME/lame-$LAME.tar.gz" "$LAME_SHA"

build() ( # arch
  A="$1"; W="$WORK/$A"; FLAGS="-arch $A -mmacosx-version-min=14.0"
  mkdir -p "$W"
  tar xf "src/lame-$LAME.tar.gz" -C "$W"; tar xf "src/ffmpeg-$FFMPEG.tar.xz" -C "$W"
  cd "$W/lame-$LAME"
  HOST=aarch64-apple-darwin; [ "$A" = x86_64 ] && HOST=x86_64-apple-darwin
  ./configure --host="$HOST" --prefix="$W/lame" --disable-shared --enable-static --disable-frontend --disable-decoder --disable-dependency-tracking \
    CC=clang CFLAGS="-O2 $FLAGS" LDFLAGS="$FLAGS"
  make -j"$JOBS"; make install
  cd "$W/ffmpeg-$FFMPEG"
  ./configure --cc=clang --arch="$A" --target-os=darwin --enable-cross-compile \
    --extra-cflags="$FLAGS -I$W/lame/include" --extra-ldflags="$FLAGS -L$W/lame/lib" \
    --disable-everything --disable-autodetect --disable-network --disable-doc --disable-debug --disable-ffplay --disable-avdevice --disable-x86asm \
    --enable-zlib --enable-libmp3lame \
    --enable-protocol=file,pipe \
    --enable-demuxer=matroska,mov,mpegts,mp3,aac,ogg,flac,wav,flv,srt,webvtt,concat,ffmetadata,image2,image2pipe,image_webp_pipe,image_jpeg_pipe,image_png_pipe \
    --enable-muxer=mp3,mp4,mov,ipod,matroska,webm,adts,mpegts,wav,srt,webvtt,ffmetadata,image2,null \
    --enable-decoder=opus,vorbis,aac,aac_latm,mp3,mp3float,flac,alac,ac3,eac3,pcm_s16le,h264,hevc,vp8,vp9,webp,png,mjpeg,srt,subrip,webvtt,movtext \
    --enable-encoder=libmp3lame,png,mjpeg,pcm_s16le,srt,subrip,movtext \
    --enable-parser=opus,vorbis,aac,aac_latm,mpegaudio,flac,ac3,h264,hevc,vp8,vp9,av1,webp,png,mjpeg,webvtt \
    --enable-bsf=aac_adtstoasc,h264_mp4toannexb,hevc_mp4toannexb,extract_extradata,vp9_superframe,vp9_superframe_split,av1_metadata,setts,null \
    --enable-filter=aresample,aformat,anull,atrim,volume,scale,format,null,trim,crop,copy
  make -j"$JOBS" ffmpeg ffprobe
)
# In the background so that "set -e" still applies inside build
for A in arm64 x86_64; do build "$A" > "$WORK/$A.log" 2>&1 & echo $! > "$WORK/$A.pid"; done
for A in arm64 x86_64; do
  wait "$(cat "$WORK/$A.pid")" || { tail -40 "$WORK/$A.log"; exit 1; }
  grep "^License:" "$WORK/$A.log"
done
for T in ffmpeg ffprobe; do
  lipo -create "$WORK/arm64/ffmpeg-$FFMPEG/$T" "$WORK/x86_64/ffmpeg-$FFMPEG/$T" -output "out/$T"
  strip -x "out/$T"
done
cp "$WORK/arm64/ffmpeg-$FFMPEG/COPYING.LGPLv2.1" ../tools/licenses/FFmpeg-LGPL-2.1.txt
cp "$WORK/arm64/lame-$LAME/COPYING" ../tools/licenses/LAME-LGPL-2.0.txt
ls -l out
