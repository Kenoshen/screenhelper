#!/bin/bash
# Builds a universal (arm64 + x86_64) ScreenHelper.app and ScreenHelper.dmg into build/.
#
# Environment:
#   VERSION             Stamp the bundle version (e.g. 1.2.0).
#   SIGN_IDENTITY       Code signing identity, e.g. "Developer ID Application".
#                       Unset means ad-hoc signing (local use only, no notarization).
#   Notarization (only with SIGN_IDENTITY), either:
#     NOTARY_PROFILE    A keychain profile saved with `xcrun notarytool store-credentials`.
#   or an App Store Connect API key:
#     NOTARY_KEY_PATH, NOTARY_KEY_ID, NOTARY_ISSUER_ID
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

IDENTITY="${SIGN_IDENTITY:-}"
if [[ -n "$IDENTITY" ]]; then
    codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
else
    codesign --force --sign - "$APP"
fi
codesign --verify --strict --verbose=2 "$APP"

# Disk image: the app plus an Applications shortcut to drag it onto.
DMG="build/ScreenHelper.dmg"
STAGE="build/dmg"
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname ScreenHelper -srcfolder "$STAGE" -ov -format UDZO "$DMG"
rm -rf "$STAGE"

if [[ -z "$IDENTITY" ]]; then
    echo "Built $APP and $DMG (ad-hoc signed, not notarized)"
    exit 0
fi

codesign --force --timestamp --sign "$IDENTITY" "$DMG"

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    AUTH=(--keychain-profile "$NOTARY_PROFILE")
elif [[ -n "${NOTARY_KEY_PATH:-}" ]]; then
    AUTH=(--key "$NOTARY_KEY_PATH" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID")
else
    echo "Built $APP and $DMG (signed, not notarized: no notary credentials set)"
    exit 0
fi

RESULT="$(xcrun notarytool submit "$DMG" "${AUTH[@]}" --wait --output-format json)"
STATUS="$(plutil -extract status raw - <<<"$RESULT")"
if [[ "$STATUS" != "Accepted" ]]; then
    SUBMISSION_ID="$(plutil -extract id raw - <<<"$RESULT")"
    echo "Notarization failed with status: $STATUS" >&2
    xcrun notarytool log "$SUBMISSION_ID" "${AUTH[@]}" >&2
    exit 1
fi

xcrun stapler staple "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"

echo "Built $APP and $DMG (signed and notarized)"
