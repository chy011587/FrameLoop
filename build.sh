#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/FrameLoop.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources/zh_CN.lproj"
xcrun swiftc -swift-version 5 -target arm64-apple-macos14.0 -O \
  -module-cache-path "$PWD/.build/modules" Sources/*.swift -o "$contents/MacOS/FrameLoop"
plutil -lint Resources/Info.plist
cp Resources/Info.plist "$contents/"
cp Resources/Loop.icns LICENSE.txt NOTICE.txt "$contents/Resources/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
