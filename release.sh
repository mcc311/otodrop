#!/bin/bash
# 簽章、公證並打包成 dist/OtoDrop-<版本>.zip，再更新 Homebrew cask。不會上傳到 GitHub。
# 需要：SIGN_ID（Developer ID Application 憑證）；notarytool 設定檔名稱預設為 notary。
set -euo pipefail
cd "$(dirname "$0")"
: "${SIGN_ID:?請設定 SIGN_ID}"
VERSION="$(cat VERSION)"
ZIP="dist/OtoDrop-$VERSION.zip"
mkdir -p dist
./build.sh
ditto -c -k --keepParent OtoDrop.app dist/upload.zip
xcrun notarytool submit dist/upload.zip --keychain-profile "${NOTARY_PROFILE:-notary}" --wait --timeout 9m | tee dist/notary.log
rm dist/upload.zip
grep -q 'status: Accepted' dist/notary.log
xcrun stapler staple OtoDrop.app
rm -f "$ZIP"
# 不帶延伸屬性，避免解壓縮後多出 ._ 檔而破壞簽章
ditto -c -k --norsrc --noextattr --keepParent OtoDrop.app "$ZIP"
SHA="$(shasum -a 256 "$ZIP" | cut -d' ' -f1)"
sed -i '' -e "s/^  version .*/  version \"$VERSION\"/" -e "s/^  sha256 .*/  sha256 \"$SHA\"/" homebrew/Casks/otodrop.rb
echo "$ZIP $SHA"
