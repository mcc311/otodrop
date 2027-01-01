#!/bin/bash
# Signs, notarizes and packages dist/OtoDrop.dmg, then updates the Homebrew cask. Uploads nothing to GitHub.
# Needs SIGN_ID (Developer ID Application certificate). The notarytool profile defaults to "notary".
# NOTARY_KEYCHAIN is the keychain file with that profile, if it is not in the default one, which cannot be read while the screen is locked.
set -euo pipefail
cd "$(dirname "$0")"
: "${SIGN_ID:?Set SIGN_ID}"
VERSION="$(cat VERSION)"
DMG="dist/OtoDrop.dmg"   # the name stays the same so the website can link to the latest release
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p dist

notarize() {
  xcrun notarytool submit "$1" --keychain-profile "${NOTARY_PROFILE:-notary}" ${NOTARY_KEYCHAIN:+--keychain "$NOTARY_KEYCHAIN"} --wait --timeout 9m | tee "$WORK/notary.log"
  grep -q 'status: Accepted' "$WORK/notary.log"
}

./tools/build.sh   # includes the latest yt-dlp
./build.sh
ditto -c -k --keepParent OtoDrop.app "$WORK/app.zip"
notarize "$WORK/app.zip"
xcrun stapler staple OtoDrop.app

mkdir "$WORK/disk"
ditto --norsrc --noextattr OtoDrop.app "$WORK/disk/OtoDrop.app"
ln -s /Applications "$WORK/disk/Applications"
rm -f "$DMG"
hdiutil create -quiet -volname OtoDrop -srcfolder "$WORK/disk" -fs HFS+ -format ULMO "$DMG"
codesign --timestamp --sign "$SIGN_ID" "$DMG"
notarize "$DMG"
xcrun stapler staple "$DMG"

# The LGPL asks for the source of the bundled ffmpeg and LAME: attach these to the release as well
cp ffmpeg/src/*.tar.* dist/
SHA="$(shasum -a 256 "$DMG" | cut -d' ' -f1)"
sed -i '' -e "s/^  version .*/  version \"$VERSION\"/" -e "s/^  sha256 .*/  sha256 \"$SHA\"/" homebrew/Casks/otodrop.rb
echo "$DMG $SHA"
