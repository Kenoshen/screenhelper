# ScreenHelper

A macOS menu bar app for fixing display roles when the wrong screen ends up as the main display (for example with ProPresenter, a projector and a confidence monitor).

Press **⌃⌥⌘D** from any app. An overlay opens on every connected screen. Each one shows that screen's big letter (A, B, C…) and a shared table where you choose which display is **Main** (the one with the menu bar), **2** and **3**. Apply turns mirroring off, sets the main display, lines the others up left to right, and saves it in macOS's display preferences. Whichever screen you can see is enough to fix the setup.

## Build

Requires macOS 13+, the Swift toolchain (Xcode or Command Line Tools) and, for the app bundle, `brew install create-dmg`.

```sh
swift build        # debug build
swift test         # core logic tests
scripts/build-app.sh   # universal app bundle and installer at build/ScreenHelper.app and .dmg
```

The app icon and the DMG window background are drawn in code under `scripts/art/`. After changing a drawing, run `scripts/art/build-art.sh` to regenerate `Resources/AppIcon.icns` and `Resources/dmg-background.tiff`.

`build-app.sh` lays out the DMG window by scripting Finder. A tiling window manager such as yabai can resize that window mid-build; exclude Finder from it while building locally.

## Install

1. Download `ScreenHelper.dmg` from the [latest release](https://github.com/Kenoshen/screenhelper/releases/latest) and open it.
2. Drag `ScreenHelper` onto the `Applications` shortcut.
3. Open it from Applications. A `display.2` icon appears in the menu bar (no Dock icon).
4. Choose **Launch at Login** from the menu. macOS may ask you to approve it under System Settings → General → Login Items.

ScreenHelper updates itself: it checks for a new release once a day and offers to install it. **Check for Updates…** in the menu checks right away.

## Release

Push a version tag and GitHub Actions tests, builds, signs with Developer ID, notarizes and publishes `ScreenHelper.dmg` to a release, along with the `appcast.xml` feed that installed copies check for updates (via [Sparkle](https://sparkle-project.org), at `releases/latest/download/appcast.xml`):

```sh
git tag v1.1.0
git push origin v1.1.0
```

The workflow needs these repository secrets:

| Secret | Value |
|---|---|
| `DEVELOPER_ID_P12_BASE64` | Developer ID Application certificate + private key exported as .p12, base64-encoded |
| `DEVELOPER_ID_P12_PASSWORD` | Password for that .p12 |
| `NOTARY_KEY_P8_BASE64` | App Store Connect API key (.p8), base64-encoded |
| `NOTARY_KEY_ID` | That key's ID |
| `NOTARY_ISSUER_ID` | The App Store Connect issuer ID |
| `SPARKLE_ED_PRIVATE_KEY` | Sparkle update-signing private key (from `generate_keys -x`); its public half is `SUPublicEDKey` in `Resources/Info.plist` |

Without `SIGN_IDENTITY` set, `scripts/build-app.sh` makes an ad-hoc signed build for local use.

## Use

| Key | Effect |
|---|---|
| ⌃⌥⌘D | Open the overlays; press again to close |
| ↑ / ↓ or a screen's letter | Choose a screen (the highlighted row) |
| M or 1, 2, 3… | Give the highlighted screen that role (swaps with whoever holds it) |
| ← / → | Move its role one step toward / away from Main |
| Return | Apply |
| Esc | Close without applying |

All overlays share one state, and the mouse works too (click a role segment, **Apply**, ✕). The last applied assignment for a set of displays is pre-filled next time, so a repeat fix is ⌃⌥⌘D then Return. If ProPresenter still doesn't see its screens afterward, re-select them in ProPresenter's settings.
