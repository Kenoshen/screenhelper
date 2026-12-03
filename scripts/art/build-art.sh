#!/bin/bash
# Regenerates Resources/AppIcon.icns and Resources/dmg-background.tiff from the
# Swift drawing scripts in this folder. Run after changing either drawing.
set -euo pipefail

cd "$(dirname "$0")/../.."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# App icon: every size macOS asks for, packed into an .icns.
swift scripts/art/make-icon.swift "$WORK/icon.png"
ICONSET="$WORK/AppIcon.iconset"
mkdir "$ICONSET"
for SIZE in 16 32 128 256 512; do
    sips -z "$SIZE" "$SIZE" "$WORK/icon.png" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" > /dev/null
    DOUBLE=$((SIZE * 2))
    sips -z "$DOUBLE" "$DOUBLE" "$WORK/icon.png" --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" > /dev/null
done
iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns

# DMG background: 1x and 2x in one TIFF so Finder stays sharp on Retina screens.
swift scripts/art/make-dmg-background.swift 1 "$WORK/background.png"
swift scripts/art/make-dmg-background.swift 2 "$WORK/background@2x.png"
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" -out Resources/dmg-background.tiff

echo "Wrote Resources/AppIcon.icns and Resources/dmg-background.tiff"
