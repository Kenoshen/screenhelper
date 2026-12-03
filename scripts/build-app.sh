#!/bin/bash
# Builds a universal (arm64 + x86_64) ScreenHelper.app into build/ and zips it
# for distribution. Set VERSION (e.g. VERSION=1.2.0) to stamp the bundle.
set -euo pipefail

cd "$(dirname "$0")/.."

FLAGS=(-c release --arch arm64 --arch x86_64)

swift build "${FLAGS[@]}"
BIN_DIR="$(swift build "${FLAGS[@]}" --show-bin-path)"

APP="build/ScreenHelper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/ScreenHelper" "$APP/Contents/MacOS/ScreenHelper"
cp Resources/Info.plist "$APP/Contents/Info.plist"

if [[ -n "${VERSION:-}" ]]; then
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
    plutil -replace CFBundleVersion -string "$VERSION" "$APP/Contents/Info.plist"
fi

codesign --force --sign - "$APP"
codesign --verify --verbose "$APP"

ZIP="build/ScreenHelper.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

echo "Built $APP and $ZIP"
