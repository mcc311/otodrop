#!/bin/bash
# Builds OtoDrop.app (Apple silicon + Intel). Signs with SIGN_ID if set, otherwise ad hoc for local use.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(cat VERSION)"
APP="OtoDrop.app"
BINARIES=()
for ARCH in arm64 x86_64; do
  OPTIONS=(-c release --product OtoDrop --triple "$ARCH-apple-macosx14.0" --scratch-path ".build/$ARCH")
  swift build "${OPTIONS[@]}"
  BINARIES+=("$(swift build "${OPTIONS[@]}" --show-bin-path)/OtoDrop")
done
[ -x ffmpeg/out/ffmpeg ] && [ -x ffmpeg/out/ffprobe ] || ./ffmpeg/build.sh
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Helpers" "$APP/Contents/Resources"
lipo -create "${BINARIES[@]}" -output "$APP/Contents/MacOS/OtoDrop"
strip -S -x "$APP/Contents/MacOS/OtoDrop"   # drop debug info, which contains local paths
cp ffmpeg/out/ffmpeg ffmpeg/out/ffprobe "$APP/Contents/Helpers/"
cp -R ffmpeg/licenses icon/AppIcon.icns lang/*.lproj "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleName</key><string>OtoDrop</string>
<key>CFBundleDisplayName</key><string>OtoDrop</string>
<key>CFBundleIdentifier</key><string>io.github.mcc311.otodrop</string>
<key>CFBundleExecutable</key><string>OtoDrop</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSDownloadsFolderUsageDescription</key><string>Saves your downloads to the Downloads folder.</string>
</dict></plist>
PLIST
SIGN=(--sign -)
[ -z "${SIGN_ID:-}" ] || SIGN=(--options runtime --timestamp --sign "$SIGN_ID")
codesign --force "${SIGN[@]}" "$APP/Contents/Helpers/ffmpeg" "$APP/Contents/Helpers/ffprobe"
codesign --force "${SIGN[@]}" "$APP"
codesign --verify --strict --deep "$APP"
echo "Built $APP $VERSION"
