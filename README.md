# LumaView

<p align="center"><img src="docs/promotion/lumaview-overview-en.webp" width="790" alt="LumaView — Browse images in multiple windows, inspect EXIF data and read PDFs."></p>

**A lightweight native image viewer for macOS.**

## 中文简介

**LumaView2** 是一款轻巧的原生 macOS 看图软件，支持多窗口浏览图片、查看
EXIF 信息、播放动态图片和阅读 PDF。1.3.2 支持从窗口空白区域或图片留白直接拖动
窗口，并让图片拖动严格遵循鼠标缩放与抓手设置。1.3.1 将主窗口、设置和关于界面的整个框架
升级为 macOS 26 原生**液态玻璃**，同时继续保持 macOS 12 及以上的兼容性。

[查看简体中文完整说明](README.zh-CN.md) · [查看 1.2.0 变更](CHANGELOG.md)

> **Personal fork note:** This repository is a development fork of
> `ixiehao/LumaView`, released independently as **LumaView2** with Bundle ID
> `com.emotionalkode.lumaview2`. See [Fork changes](FORK_CHANGES.md) for the
> added trackpad gestures, sensitivity-adjustable mouse-wheel browsing,
> selectable zoom and hand-pan mouse buttons, configurable canvas and unified
> window, boundary feedback, and image transition behavior.
> Download links and the website
> below belong to the **original upstream 2.0.1 release**, not to this fork's
> unsigned preview builds.

## LumaView2 1.3.2

[Apple Silicon arm64 ZIP](https://github.com/emotionalKode/LumaView2/releases/download/v1.3.2/LumaView2-1.3.2-macOS-arm64-adhoc.zip) · [SHA-256](https://github.com/emotionalKode/LumaView2/releases/download/v1.3.2/LumaView2-1.3.2-macOS-arm64-adhoc.zip.sha256) · [Release notes](https://github.com/emotionalKode/LumaView2/releases/tag/v1.3.2)

Apple Silicon only · ad-hoc signed · not notarized by Apple.

Open an image or folder and browse with the arrow keys. Everyday controls stay
close at hand.

**LumaView 2.0.1** — [Apple Silicon DMG](https://github.com/ixiehao/LumaView/releases/download/v2.0.1/LumaView-2.0.1-Mac-AppleSilicon-Notarized.dmg) · [Intel DMG](https://github.com/ixiehao/LumaView/releases/download/v2.0.1/LumaView-2.0.1-Mac-Intel-Notarized.dmg) · [Website](https://ixiehao.github.io/LumaView/) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [Changelog](CHANGELOG.md)

macOS 12+ · Separate Apple Silicon and Intel installers · ~2 MB each

Apple menu → **About This Mac**: choose Apple Silicon for an M-series chip, or Intel for an Intel processor.

## LumaView & LumaxView

LumaView brings together Luma, the brightness information in digital images, and View, the act of looking and appreciating. LumaxView carries this idea forward, with X symbolizing exploration, extension and endless possibilities. LumaView is our original open-source brand for GitHub downloads, and LumaxView is our brand for the Mac App Store edition. They share one core codebase and the same goal: a lightweight, fluid and elegant image viewing experience for every Mac user.

*See the light. Explore beyond.*

[Discover the LumaxView brand](https://github.com/ixiehao/LumaxView)

## LumaView in use

| Open a file | Browse its folder |
| --- | --- |
| ![LumaView native welcome screen with a button to open a file or folder](website/assets/lumaview-welcome.webp) | ![LumaView browsing images with folder position and previous-next controls](website/assets/lumaview-browse.webp) |

## Highlights

- **Browse folders** — open from Finder, choose a file or folder, or drag it in; use `←` / `→` for the previous and next image.
- **See the details** — fit, zoom, pan, rotate, print and inspect embedded EXIF information.
- **Play and read** — play animated GIF and WebP; use `↑` / `↓` to turn PDF pages and keep your reading position.
- **Compare images** — open separate windows, each with its own zoom and browsing position.
- **Built for the Mac** — native SwiftUI, seven languages, Light / Dark / System appearance, and default-app settings.

## Supported formats

- **Images:** JPEG (`.jpg`, `.jpeg`), PNG, HEIC / HEIF, GIF, WebP, TIFF (`.tif`, `.tiff`), BMP, ICO, ICNS and JPEG 2000 (`.jp2`, `.j2k`). Animated GIF and WebP can play.
- **HDR photos:** on macOS 15 or later, gain-map HDR in HEIC / HEIF and JPEG and native extended-range still images supported by the system can use the current display’s EDR headroom. Turn **Image → Show HDR** off to compare the SDR rendering. Older systems and SDR displays keep the ordinary tone-mapped view.
- **Camera RAW:** `.raw`, DNG, CR2, NEF, ARW, ORF, RW2 and other formats supported by macOS.
- **Documents:** multi-page PDF and the embedded preview of a Sketch (`.sketch`) document.
- **System-dependent:** AVIF and JPEG XL (`.jxl`), as well as other image formats recognized by macOS.

Decoding depends on the macOS version, installed codecs and the individual file. Recognizing a file extension does not guarantee that every file can be opened. Sketch displays its preview, not editable layers.

## Install

1. Download the DMG for [Apple Silicon](https://github.com/ixiehao/LumaView/releases/download/v2.0.1/LumaView-2.0.1-Mac-AppleSilicon-Notarized.dmg) or [Intel](https://github.com/ixiehao/LumaView/releases/download/v2.0.1/LumaView-2.0.1-Mac-Intel-Notarized.dmg).
2. Open it and drag **LumaView.app** to **Applications**.
3. Open LumaView from Applications. To open an image directly, Control-click it in Finder and choose **Open With → LumaView**.

Use **Help → Check for Updates…** to check manually. When a new version is available, **View Version** opens the release page and keeps your windows open. Quit with `⌘Q` before replacing the app, or use **Go to Download and Quit** from the update dialog.

### Signing and first launch

The LumaView 2.0.1 installers for Apple Silicon and Intel are signed with Developer ID and notarized by Apple. When macOS asks you to confirm opening a downloaded app, select **Open**.

If macOS reports that the developer cannot be verified or that the app is damaged, download the current installer again from [GitHub Releases](https://github.com/ixiehao/LumaView/releases/latest) or [report the issue](https://github.com/ixiehao/LumaView/issues). See [Apple's opening instructions](https://support.apple.com/en-us/102445). For the earlier ad-hoc-signed releases, see the [1.3.13 installation guide](https://github.com/ixiehao/LumaView/blob/v1.3.13/README.md#if-macos-blocks-the-first-launch).

### Make LumaView the default image viewer

In Finder, select an image → press `⌘I` → choose **LumaView** under **Open with** → click **Change All…**.

The DMG is only the installer. Removing it never removes LumaView or your images; to uninstall later, move `LumaView.app` from Applications to Trash.

## Shortcuts

| Action | Shortcut |
| --- | --- |
| Quit LumaView | `⌘ Q` |
| Close current window | `⌘ W` |
| Settings | `⌘ ,` |
| Open file or folder | `⌘ O` |
| Open files in new windows | `⌘ ⇧ O` |
| Previous / next PDF page | `↑` / `↓` or `Page Up` / `Page Down` |
| Show image information | `⌘ I` |
| Keep file information visible | `⌃ ⌘ I` |
| Toggle full screen | `⌃ ⌘ F` |
| Previous / next image | `←` / `→` |
| Zoom in / out | `⌘ +` (or `⌘ =`) / `⌘ -` |
| Fit image | `⌘ 0` |
| Rotate left / right | `⌘ [` / `⌘ ]` |
| Reveal in Finder | `⌘ ⇧ R` |
| Print current image | `⌘ P` |
| Move current file to Trash | `Delete` (confirmation on first use) |

In a multi-page PDF, click the page number or choose **Browse → Go to Page…**.

## Build from source

Use the macOS/Xcode toolchain described in the [development guide](docs/DEVELOPMENT.md). The built app runs on macOS 12 or later, on both Apple Silicon and Intel Macs.

```sh
open LumaView.xcodeproj
# Select the LumaView scheme, then press ⌘R.
```

Before opening a pull request, run:

```sh
./Scripts/validate-project.sh
```

Release packaging, manual QA, and performance baselines are documented in
[Release guide](docs/RELEASE.md), [QA guide](docs/QA.md), and
[Performance baseline](docs/PERFORMANCE_BASELINE.md).

## Feedback and contribution

Found a problem or have an idea? Use the structured [bug report](https://github.com/ixiehao/LumaView/issues/new?template=bug_report.yml) or [feature request](https://github.com/ixiehao/LumaView/issues/new?template=feature_request.yml) form. See [Contributing](CONTRIBUTING.md) for development expectations, [Privacy](PRIVACY.md) for local-data behavior, and [Security](SECURITY.md) for responsible disclosure.

LumaView is available under the [MIT License](LICENSE). Tabler icon attribution is listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Development documentation

[Documentation index](docs/README.md) · [Development and validation](docs/DEVELOPMENT.md) · [Website maintenance](docs/WEBSITE.md).

The official website source lives in `website/`; `docs/` is reserved for maintainer documentation.
