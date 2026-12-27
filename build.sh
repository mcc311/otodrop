#!/bin/bash
# 編譯 OtoDrop.app（Apple 晶片＋Intel）。設定 SIGN_ID 會用該憑證簽章，否則只做本機簽章。
set -euo pipefail
cd "$(dirname "$0")"
VERSION="$(cat VERSION)"
APP="OtoDrop.app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
swiftc -O -swift-version 5 -target arm64-apple-macosx14.0 main.swift glyph.swift -o "$TMP/arm64" & A=$!
swiftc -O -swift-version 5 -target x86_64-apple-macosx14.0 main.swift glyph.swift -o "$TMP/x86_64" & X=$!
wait $A; wait $X
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/OtoDrop"
cp icon/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>zh-Hant</string>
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
<key>NSDownloadsFolderUsageDescription</key><string>將下載的檔案存到「下載」資料夾</string>
</dict></plist>
PLIST
if [ -n "${SIGN_ID:-}" ]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "Built $APP $VERSION"
