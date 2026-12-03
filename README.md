# ScreenHelper

A macOS menu bar app for fixing display roles when the wrong screen ends up as the main display (for example with ProPresenter, a projector and a confidence monitor).

Press **⌃⌥⌘D** from any app. An overlay opens on every connected screen. Each one shows that screen's big letter (A, B, C…) and a shared table where you choose which display is **Main** (the one with the menu bar), **2** and **3**. Apply turns mirroring off, sets the main display, lines the others up left to right, and saves it in macOS's display preferences. Whichever screen you can see is enough to fix the setup.

## Build

Requires macOS 13+ and the Swift toolchain (Xcode or Command Line Tools).

```sh
swift build        # debug build
swift test         # core logic tests
scripts/build-app.sh   # universal app bundle at build/ScreenHelper.app
```

## Install

1. Download `ScreenHelper.zip` from the [latest release](https://github.com/Kenoshen/screenhelper/releases/latest) and unzip it (or build it yourself with `scripts/build-app.sh`).
2. Move `ScreenHelper.app` to `/Applications`.
3. The app isn't notarized by Apple, so macOS blocks a downloaded copy on first launch. Clear the download flag once in Terminal:
   ```sh
   xattr -dr com.apple.quarantine /Applications/ScreenHelper.app
   ```
4. Open it. A `display.2` icon appears in the menu bar (no Dock icon).
5. Choose **Launch at Login** from the menu. macOS may ask you to approve it under System Settings → General → Login Items.

## Release

Push a version tag and GitHub Actions builds, tests and publishes `ScreenHelper.zip` to a release:

```sh
git tag v1.0.0
git push origin v1.0.0
```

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
