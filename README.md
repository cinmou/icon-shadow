<p align="center">
  <img src="Artwork/Preview.png" alt="Icon Shadow" width="120" />
</p>

<div align="center">

# Icon Shadow

**English** · [简体中文](README.zh-Hans.md)

*A native macOS utility for adding shadows, padding, and folder badges to replacement icons.*

[![Releases](https://img.shields.io/badge/Releases-007AFF?style=for-the-badge)](https://github.com/cinmou/icon-shadow/releases/latest)
[![Changelog](https://img.shields.io/badge/Changelog-31A24C?style=for-the-badge)](CHANGELOG.md)
[![Privacy](https://img.shields.io/badge/Privacy-0A1317?style=for-the-badge)](https://quaint-windscreen-5b3.notion.site/Privacy-Policy-for-Icon-Shadow-428474154efe80f7a7b5cac3da7ef3bc)
[![Support](https://img.shields.io/badge/Support-5D6C7B?style=for-the-badge)](https://quaint-windscreen-5b3.notion.site/Technical-Support-for-Icon-Shadow-428474154efe80efbc69f846f0c8ce73)

</div>

<p align="center">
  <a href="https://apps.apple.com/us/app/icon-shadow-custom-icons/id6840813791">
    <img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="Download on the App Store" height="56" />
  </a>
</p>

---

## Overview

Icon Shadow is a native macOS 14+ utility (Apple silicon & Intel) for crafting replacement app and folder icons — everything runs locally in the App Sandbox with no uploads.

- **App icons**: calibrated macOS 26 & 27 drop shadows (824 px artwork on a 1024 px canvas, 25% opacity, 15 px blur, 8 px offset), continuous-corner masking, transparent-edge trimming, and drag-to-reframe square cropping.
- **Folder icons**: pixel-exact Finder folder colours via `QLThumbnailGenerator`, custom Colour Wheel, optional white paper sheet, plus full-colour **App Logo** badges (`480 px` / `47%`) and 3-layer **Embossed** glyphs with macOS Vision subject cutout.
- **Preview & presets**: original/processed comparison, 16 / 32 / 64 / 128 pt size strip, Auto / Light / Dark preview backgrounds, undo/redo (`⌘Z` / `⇧⌘Z`), and per-mode saved presets.
- **Import & export**: drop images (PNG, ICNS, JPEG, TIFF, HEIC, GIF, BMP, ICO, WebP, SVG, PDF), `.app` bundles, or Icon Composer `.icon` packages; copy 1024 × 1024 PNG (`⇧⌘C`), export PNG (`⇧⌘E`) or multi-resolution ICNS (`⌘E`), or apply directly to any folder (`⇧⌘A`).

## Screenshots

<p align="center">
  <img src="docs/screenshots/comparison-en.png" width="960" alt="App Icon mode: original and processed icons with live artwork and shadow controls" />
</p>

<p align="center">
  <img src="docs/screenshots/folder-en.png" width="960" alt="Folder Icon mode: custom macOS folder icon with native Finder colours and App Logo badge" />
</p>

## Usage

Install from the [Mac App Store](https://apps.apple.com/us/app/icon-shadow-custom-icons/id6840813791) ([China mainland](https://apps.apple.com/cn/app/id6840813791)) or [GitHub Releases](https://github.com/cinmou/icon-shadow/releases/latest) (DMG).

1. Drop an image, `.app`, or `.icon` package into the window, or press `⌘O`.
2. Adjust the artwork, shadow, or folder appearance in the inspector. Drag rectangular previews to reframe.
3. Click **PNG…** (`⇧⌘E`), **ICNS…** (`⌘E`), **Apply to Folder…** (`⇧⌘A`), or **File → Copy PNG** (`⇧⌘C`).

To apply an ICNS to an app, copy the exported file in Finder, open the target app’s **Get Info** window, select its top-left icon, and paste (protected system apps may reject custom icons). If your source already has a shadow, set **Opacity** (under **Shadow**) to 0; to keep its full canvas intact, also disable **Trim Edges** and **Round Mask**, set **Scale** to 100%, and set **X** / **Y** to 0. If Quick Look cannot preview an `.icon` package, export a PNG from Icon Composer first.

## Build & release

Requires Xcode 27.1+ with no third-party runtime dependencies. Open `IconShadow.xcodeproj` and run with `⌘R`, or build and test from the terminal:

```sh
swift test
./scripts/build.sh
open 'build/Icon Shadow.app'
```

- [CHANGELOG.md](CHANGELOG.md) · [Releasing & notarisation](docs/Releasing.md) · [Editable app icon](Artwork/IconShadow.icon)

Built with Swift 6, SwiftUI, AppKit, Core Graphics, Core Animation, Core Image, and Vision, with in-process ICNS encoding under the App Sandbox. Localised in English and Simplified Chinese.

## Acknowledgements

Workflow, packaging, and rendering references from [macOSicons Icon Toolkit](https://macosicons.com/editor/toolkit), [macicon](https://github.com/DarkRader/macicon), and [iccir’s macOS icon templates](https://gist.github.com/iccir/053ebec1ad3a53fad3dbfbf76743ea94).

## License

[MIT](LICENSE).
