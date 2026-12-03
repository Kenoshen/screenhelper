#!/bin/bash
# Builds a universal (arm64 + x86_64) ScreenHelper.app into build/.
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

codesign --force --sign - "$APP"
codesign --verify --verbose "$APP"

echo "Built $APP"
