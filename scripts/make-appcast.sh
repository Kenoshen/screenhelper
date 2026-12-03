#!/bin/bash
# Writes build/appcast.xml describing build/ScreenHelper.dmg as the latest release.
# Run after build-app.sh (the DMG must be final: signed, notarized and stapled).
#
# Usage: SPARKLE_KEY_FILE=path/to/private.key scripts/make-appcast.sh 1.2.0
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="$1"
DMG="build/ScreenHelper.dmg"
REPO="https://github.com/Kenoshen/screenhelper"
SIGN_UPDATE=".build/artifacts/sparkle/Sparkle/bin/sign_update"

# Prints: sparkle:edSignature="…" length="…"
SIGNATURE="$("$SIGN_UPDATE" --ed-key-file "$SPARKLE_KEY_FILE" "$DMG")"
PUB_DATE="$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")"
MIN_OS="$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)"

cat > build/appcast.xml <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>ScreenHelper</title>
    <item>
      <title>Version $VERSION</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MIN_OS</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>$REPO/releases/tag/v$VERSION</sparkle:fullReleaseNotesLink>
      <enclosure url="$REPO/releases/download/v$VERSION/ScreenHelper.dmg" type="application/octet-stream" $SIGNATURE/>
    </item>
  </channel>
</rss>
EOF

echo "Wrote build/appcast.xml for $VERSION"
