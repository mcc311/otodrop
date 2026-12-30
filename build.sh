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
[ -d tools/out ] || ./tools/build.sh
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create "${BINARIES[@]}" -output "$APP/Contents/MacOS/OtoDrop"
strip -S -x "$APP/Contents/MacOS/OtoDrop"   # drop debug info, which contains local paths
cp -R tools/out "$APP/Contents/Resources/tools"
cp -R tools/licenses icon/AppIcon.icns lang/*.lproj "$APP/Contents/Resources/"
cp LICENSE THIRD-PARTY-NOTICES.md "$APP/Contents/Resources/licenses/"
# Xcode does this by itself: it lists the app's actions for Spotlight and Shortcuts
LISTS="$(mktemp -d)"
trap 'rm -rf "$LISTS"' EXIT
find "$PWD/Sources" -name '*.swift' > "$LISTS/sources"
find "$PWD/.build/arm64/out/Intermediates.noindex/OtoDrop.build/Release" -name '*.swiftconstvalues' > "$LISTS/values"
xcrun appintentsmetadataprocessor --output "$APP/Contents/Resources" --module-name OtoDrop --force --quiet-warnings \
  --toolchain-dir "$(dirname "$(dirname "$(dirname "$(xcrun -f swiftc)")")")" --sdk-root "$(xcrun --show-sdk-path)" \
  --xcode-version "$(xcodebuild -version | awk '/Build/ { print $3 }')" --platform-family macOS --deployment-target 14.0 \
  --target-triple arm64-apple-macosx14.0 --source-file-list "$LISTS/sources" --swift-const-vals-list "$LISTS/values" > "$LISTS/log" 2>&1 || { cat "$LISTS/log"; exit 1; }
[ -s "$APP/Contents/Resources/Metadata.appintents/extract.actionsdata" ] || { cat "$LISTS/log"; echo "No actions for Spotlight"; exit 1; }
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
<key>NSDesktopFolderUsageDescription</key><string>Saves your downloads to the folder you chose.</string>
<key>NSDocumentsFolderUsageDescription</key><string>Saves your downloads to the folder you chose.</string>
<key>NSRemovableVolumesUsageDescription</key><string>Saves your downloads to the folder you chose.</string>
<key>NSNetworkVolumesUsageDescription</key><string>Saves your downloads to the folder you chose.</string>
</dict></plist>
PLIST
SIGN=(--sign -)
[ -z "${SIGN_ID:-}" ] || SIGN=(--options runtime --timestamp --sign "$SIGN_ID")
TOOLS="$APP/Contents/Resources/tools"
codesign --force "${SIGN[@]}" "$TOOLS/ffmpeg" "$TOOLS/ffprobe" "$TOOLS/python/bin/python3" "$TOOLS"/python/lib/python3.13/lib-dynload/*.so
codesign --force "${SIGN[@]}" --entitlements tools/javascript.entitlements "$TOOLS/javascript"
codesign --force "${SIGN[@]}" "$APP"
codesign --verify --strict --deep "$APP"
echo "Built $APP $VERSION"
