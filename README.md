<p align="center">
  <img src="Artwork/Preview.png" alt="Icon Shadow" width="120" />
</p>

<div align="center">

# Icon Shadow

**English** · [简体中文](README.zh-Hans.md)

*A native macOS utility for adding shadows and padding to replacement app icons.*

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

Drop in an image or a macOS application, adjust the icon’s size and shadow, and export an ICNS ready to use in Finder. Icon Shadow runs locally and does not upload your artwork.

<p align="center">
  <img src="docs/screenshots/comparison-en.png" width="960" alt="App Icon mode: original and processed icons with live artwork and shadow controls">
</p>

<p align="center">
  <img src="docs/screenshots/folder-en.png" width="960" alt="Folder Icon mode: custom macOS folder icon with native Finder colors and App Logo badge">
</p>

## Features

- **App Icon mode:** Add calibrated macOS drop shadows, continuous-corner masking, and automatic transparent-edge trimming to images, `.app` bundles, or Icon Composer `.icon` packages.
- **Folder Icon mode:** Create custom macOS folder icons with full-color **App Logo** badges (calibrated to Apple's `480 px` / `47%` ratio) or native 3-layer **Embossed** glyphs with macOS Vision smart subject cutouts from any image, `.app`, or `.icon`.
- **Native folder colors & paper sheet:** Pixel-exact Finder colors (Default, Red, Orange, Yellow, Green, Blue, Purple, Gray) rendered directly via `QLThumbnailGenerator`, a custom Color Wheel, and an optional white paper sheet matching non-empty macOS folders.
- **Apply to Folder… (`⇧⌘A`):** Apply generated multi-resolution icons directly to any folder via the native folder picker, copy a 1024 × 1024 PNG (`⇧⌘C`), or export 1024 × 1024 PNG and multi-resolution ICNS.
- **Native image & `.icon` decoding:** PNG, ICNS, JPEG, TIFF, HEIC, GIF, BMP, ICO, WebP and other Image I/O formats supported by your macOS version, native SVG/PDF rasterization, and flattened Quick Look previews of Icon Composer `.icon` packages (if Quick Look cannot preview a package, export a PNG from Icon Composer first).
- **Live previews, undo & presets:** Original/processed comparison, 16 / 32 / 64 / 128 pt size preview strip, Auto / Light / Dark preview backgrounds, undo/redo, per-mode saved presets, macOS 26 and macOS 27 presets, and English / Simplified Chinese localization.

## Requirements

macOS 14 or later. Supports Apple silicon and Intel Macs.

## Installation

Install Icon Shadow from the Mac App Store ([United States](https://apps.apple.com/us/app/icon-shadow-custom-icons/id6840813791) · [China mainland](https://apps.apple.com/cn/app/id6840813791)), or [download the DMG from GitHub](https://github.com/cinmou/icon-shadow/releases/latest) and drag **Icon Shadow** into **Applications**.

## Usage

1. Drop an image, `.app`, or `.icon` package into the window, or choose **File → Open…** (`⌘O`).
2. Use the default preset or adjust the artwork and shadow in the inspector.
3. Choose **PNG…** (`⇧⌘E`) or **ICNS…** (`⌘E`) at the bottom of the right-hand panel (or **File → Export PNG…** / **Export ICNS…**). To paste the processed icon into another app, choose **File → Copy PNG** (`⇧⌘C`) for a 1024 × 1024 image.

Rectangular images start with a centered square crop. Drag the processed preview horizontally for landscape images or vertically for portraits to reframe. Click the background button in the toolbar to cycle between Auto, Light, and Dark preview backgrounds. Animated images use their first frame and PDFs use their first page. SVG/PDF artwork is rasterized to fit a 1024 px longest edge, preserving its proportions and transparency. Additional codecs, including AVIF and camera RAW, depend on the installed macOS decoders; raster inputs retain the 8192 px per-edge limit. Dropping an app reads its Finder icon without launching or modifying the app.

Export uses the source filename with the selected extension. During slider dragging, a lighter preview keeps updates responsive; releasing the slider restores the full 1024 px preview, and exports always render at 1024 × 1024.

To apply the result, select the exported ICNS in Finder and copy it. Open the target application's **Get Info** window, select the small icon in its upper-left corner, and paste.

Protected system applications may reject custom icons. Icon Shadow exports icon files; it does not modify installed application bundles.

## Presets and existing shadows

The macOS 26 and 27 presets currently share the same exterior-shadow settings, calibrated against exported system icons: 824 px artwork on a 1024 px canvas, black at 25% opacity, a 15 px Gaussian blur and an 8 px downward offset. These settings reproduce a static silhouette and shadow; glass materials and internal lighting remain part of your source artwork.

If your source already has a shadow, set **Opacity** (under **Shadow**) to 0 to avoid adding another one. To preserve an already finished icon's canvas, also disable **Trim Edges** and **Round Mask**, set **Scale** to 100%, and keep **X** and **Y** at 0. An existing shadow cannot be separated reliably from flattened artwork. Enlarging a low-resolution source does not recover missing detail.

## Build from source

Requires Xcode 27.1 or later, including Icon Composer support for the layered application icon. No third-party runtime dependencies are required.

Open `IconShadow.xcodeproj`, select **IconShadow → My Mac**, and run with `⌘R`. For a local Release build:

```sh
./scripts/build.sh
open 'build/Icon Shadow.app'
```

Run the rendering and export tests with:

```sh
swift test
```

The Swift package contains the rendering engine and its tests. Use the Xcode project to edit and build the application. The app uses Swift 6, SwiftUI, AppKit, Core Graphics, Core Animation and Core Image, with native in-process ICNS encoding under the macOS App Sandbox.

Developer ID signing, notarization and DMG packaging are documented in [Releasing](docs/Releasing.md). The editable application icon is [Artwork/IconShadow.icon](Artwork/IconShadow.icon).

## Contributing

Issues and pull requests are welcome. For rendering problems, include the input format and dimensions, macOS version, settings, and screenshots of the expected and actual result. Use artwork you have permission to share. Run `swift test` and build the application before submitting code changes.

## Acknowledgments

- [macOSicons Icon Toolkit](https://macosicons.com/editor/toolkit) for the workflow reference.
- [macicon](https://github.com/DarkRader/macicon) for the packaging reference.
- [iccir's macOS icon templates](https://gist.github.com/iccir/053ebec1ad3a53fad3dbfbf76743ea94) for the original rendering measurements.

## License

[MIT](LICENSE).
