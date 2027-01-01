# LumaView2

**LumaView2** is an independently maintained image viewer for macOS, focused on
fast folder browsing, precise image inspection, and a native Liquid Glass
interface.

[Latest GitHub release](https://github.com/emotionalKode/LumaView2/releases/latest) ·
[简体中文](README.zh-CN.md) · [日本語](README.ja.md) ·
[Changelog](CHANGELOG.md)

## Derivative development notice

LumaView2 is a modified, independently maintained derivative of the original
open-source **LumaView** project. It is not the official LumaView distribution
and does not represent the original project or its maintainers. The original
project's copyright and attribution remain with its authors. LumaView2 continues
to comply with the MIT License; see [LICENSE](LICENSE) and
[Tabler Icons License](LumaView/Resources/Tabler-Icons-LICENSE.txt).

## Features

- Open individual images, folders, PDFs, and Sketch documents, including files
  opened from Finder or dragged into the window.
- Browse with the arrow keys, mouse wheel, trackpad gestures, or the toolbar;
  enlarged images support pointer-anchored zoom and hand panning.
- Configurable mouse-button roles for drag zoom and hand panning.
- Click and drag non-control window areas to move the document window; image
  dragging follows the configured zoom and hand settings.
- Inspect EXIF and camera metadata, toggle HDR display where supported, rotate,
  fit, zoom, print, and play animated images.
- Native Liquid Glass window and control surfaces on macOS 26 and later, with
  the established opaque interface preserved on macOS 13–25.
- Light, Dark, and System appearance; seven interface languages; configurable
  shortcuts; default image-viewer settings; privacy-conscious update checking.

## Supported content

Common image formats include JPEG, PNG, HEIC/HEIF, TIFF, GIF, WebP, BMP, and
other formats supported by macOS ImageIO. PDF, multi-page PDF, and Sketch
documents are also supported. Availability can depend on the installed macOS
version and the file's codec.

## Requirements and installation

- macOS 13 or later
- The current public download is an Apple Silicon `arm64` build
- Download the ZIP and its `.sha256` file from the
  [latest release](https://github.com/emotionalKode/LumaView2/releases/latest)
- Move `LumaView2.app` to Applications and open it

Public fork builds are ad-hoc signed and are not notarized by Apple. If macOS
blocks the first launch, use **System Settings → Privacy & Security → Open
Anyway**. Never disable system-wide security.

## Shortcuts

Open **LumaView2 → Settings → Shortcuts** to record, clear, or restore keyboard
shortcuts for file, browsing, image, and window commands. Defaults include:

| Action | Default |
| --- | --- |
| Open | `⌘O` |
| Previous / Next image | `←` / `→` |
| Zoom in / out / Fit | `⌘+` / `⌘-` / `⌘0` |
| Rotate left / right | `⌘[` / `⌘]` |
| Previous / Next PDF page | `Page Up` / `Page Down` |
| Move to Trash | `Delete` |

Select a shortcut button and press the replacement keys; `Esc` cancels.
Conflicting configurable commands can be replaced explicitly. **Restore All
Defaults** returns every command to its original shortcut. `⌘Q` and `⌘W` remain
standard macOS application shortcuts.

## Default image viewer

Open **Settings → Default Applications** and select the formats for which
LumaView2 should appear as an available default application. macOS retains the
person's existing defaults until they explicitly confirm a change in Finder or
System Settings.

## Build and project documents

The Xcode project contains the `LumaView` app scheme, unit tests, and UI tests.
Release and packaging requirements are documented in
[the release guide](docs/RELEASE.md). Detailed implementation notes live in
[docs](docs/README.md), and notable user-facing changes are recorded in
[CHANGELOG.md](CHANGELOG.md).

Report reproducible problems through
[GitHub Issues](https://github.com/emotionalKode/LumaView2/issues).
