#!/bin/bash
# 在 Mac 上本地编译并打包未签名 IPA。
# 前置：已安装 Xcode 和 XcodeGen（brew install xcodegen）。
set -e
cd "$(dirname "$0")/.."

xcodegen generate

xcodebuild \
  -project FocusRing.xcodeproj \
  -scheme FocusRing \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP_PATH=$(find build -name 'FocusRing.app' -path '*Release-iphoneos*' | head -1)
rm -rf Payload FocusRing-unsigned.ipa
mkdir Payload
cp -R "$APP_PATH" Payload/
zip -r FocusRing-unsigned.ipa Payload
echo "已生成 FocusRing-unsigned.ipa（未签名，用 AltStore/Sideloadly 签名安装）"
