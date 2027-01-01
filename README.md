<p align="center">
  <img src="docs/readme/app-icon.png" width="112" alt="LumaView2 app icon">
</p>

<h1 align="center">LumaView2</h1>

<p align="center"><strong>A fast, native image viewer for Apple Silicon MacOs.</strong></p>

<p align="center">
  Browse folders smoothly, inspect every detail, and move through your images
  with trackpad and mouse controls that feel at home on the Mac.
</p>

<p align="center">
  <a href="https://github.com/emotionalKode/LumaView2/releases/latest"><strong>Download the latest release</strong></a>
  · <a href="README.zh-CN.md">简体中文</a>
  · <a href="README.ja.md">日本語</a>
  · <a href="CHANGELOG.md">Changelog</a>
</p>

![LumaView2 displaying original artwork called Northlight Lake in a light Liquid Glass window](docs/readme/hero-viewer.webp)

<p align="center"><em>LumaView2 1.4.3 on an Apple M1 Mac running macOS 27.3.1. The artwork is an original demo illustration.</em></p>

LumaView2 is a lightweight, native macOS image viewer built for the way you
actually look through pictures: open a folder, find the image you want, zoom
into the details, and move on without breaking your rhythm.

## A new identity, down to the details

<p align="center"><img src="docs/readme/app-icon.png" width="184" alt="The new LumaView2 app icon: a pixel-crafted black cat with amber eyes and a blue collar on a midnight background"></p>

LumaView2 now has its own visual identity: a pixel-crafted black cat with
amber eyes and a blue collar against a midnight backdrop. The new icon appears
in Finder, the title bar, the welcome screen, and the About panel.

<p align="center" class="ui-detail"><img src="docs/readme/ui-brand.webp" width="360" alt="LumaView2 title bar with native window controls, the new black cat icon, and the LumaView2 name"></p>

**Recognizable at a glance.** The new mark sits naturally beside the native
window controls and the LumaView2 name.

<p align="center" class="ui-detail"><img src="docs/readme/ui-toolbar.webp" width="650" alt="LumaView2 native toolbar controls for navigation, zoom, fit, rotation, Move to Trash, and Image Information"></p>

**Everything important stays within reach.** Native glass groups keep
navigation, zoom, fit, rotation, the red Move to Trash action, and Image
Information together in one visual rhythm.

<p align="center" class="ui-detail"><img src="docs/readme/ui-status.webp" width="480" alt="LumaView2 status pill showing Northlight Lake.jpg, image 3 of 3, and 49 percent zoom"></p>

**Useful status, without the clutter.** A quiet pill shows the current file
name, its place in the folder, and the live zoom percentage only when you need it.

## A viewer that keeps up with your hands

<p align="center"><img src="docs/readme/settings-general.webp" width="620" alt="LumaView2 General settings in Dark appearance, showing trackpad, mouse, animation, canvas, and window controls"></p>

- **Zoom where you point.** Pinch on the trackpad to zoom around the pointer,
  then pan naturally when the image is larger than the window.
- **Move through images your way.** Swipe vertically or horizontally, roll the
  mouse wheel, or use the arrow keys. Wheel sensitivity is adjustable.
- **Shape the controls around you.** Choose which mouse button zooms, which one
  grabs, and how dragging or scrolling should behave.
- **Keep the window where you put it.** Images share a consistent, configurable
  window size instead of reshaping the window on every switch.
- **Make transitions calm.** Soft crossfades keep navigation fluid and respect
  Reduce Motion.

## Make LumaView2 yours

<p align="center"><img src="docs/readme/settings-shortcuts.webp" width="620" alt="LumaView2 Shortcuts settings in Light appearance with editable file, browsing, image, and window shortcuts"></p>

Record new shortcuts, clear the ones you do not need, or restore every default
with one click. LumaView2 includes English, Simplified Chinese, Japanese,
French, Russian, Spanish, and Korean interface translations, plus Light, Dark,
and System appearances. You can also choose which image formats may open with
LumaView2 from macOS's default-app settings.

## See the whole picture

<p align="center"><img src="docs/readme/image-information.webp" width="700" alt="LumaView2 Image Information popover showing a JPEG file, its dimensions and size, and camera EXIF metadata"></p>

Open **Image Information** to see the file name, format, pixel dimensions, file
size, and available EXIF or camera metadata without leaving the image.

| What you view | What LumaView2 handles |
| --- | --- |
| Photos | JPEG, PNG, HEIC/HEIF, TIFF, GIF, WebP, BMP, and other formats supported by macOS ImageIO |
| Documents | PDF, multi-page PDF, and the embedded preview of Sketch documents |
| Motion | Animated GIF and WebP |
| Detail | EXIF and camera metadata, HDR still images on supported hardware, rotation, zoom, and printing |

HDR display requires a compatible Mac, display, system version, and image.
Format and codec availability can vary with the installed macOS version.

## Built for Apple Silicon

LumaView2 runs on **Apple Silicon `arm64` Macs with macOS 13 or later**. On
macOS 26 and later, its window, toolbar, settings, and panels use native Liquid
Glass; on macOS 13–25 it keeps the established opaque interface. Image
browsing and decoding stay on your Mac. LumaView2 checks GitHub only for
available updates or when you follow a link.

## Install

1. Open the [latest release](https://github.com/emotionalKode/LumaView2/releases/latest).
2. Download the `arm64` ZIP and its `.sha256` file.
3. Optional: verify the archive with
   `shasum -a 256 -c LumaView2-<version>-macOS-arm64-adhoc.zip.sha256`.
4. Unzip the archive, move `LumaView2.app` to **Applications**, and open it.

Public LumaView2 builds are **ad-hoc signed and not notarized by Apple**. If
macOS blocks the first launch, open **System Settings → Privacy & Security →
Open Anyway**. Never disable system-wide security.

## Default shortcuts

| Action | Shortcut |
| --- | --- |
| Open | `⌘O` |
| Open in new windows | `⇧⌘O` |
| Previous / next image | `←` / `→` |
| Zoom in / out / Fit | `⌘+` / `⌘-` / `⌘0` |
| Rotate left / right | `⌘[` / `⌘]` |
| Previous / next PDF page | `Page Up` / `Page Down` |
| Show image information | `⌘I` |
| Move to Trash | `Delete` |

All configurable shortcuts can be changed from **LumaView2 → Settings →
Shortcuts**.

## Project and credits

LumaView2 is an independently maintained derivative of the open-source
[LumaView](https://github.com/ixiehao/LumaView) project by Xie Hao. It is not
the official LumaView distribution and does not represent the original project
or its maintainers. The original copyright and attribution remain with its
authors; see [LICENSE](LICENSE) and the
[Tabler Icons License](LumaView/Resources/Tabler-Icons-LICENSE.txt).

Read the [development notes](docs/README.md), [release guide](docs/RELEASE.md),
and [changelog](CHANGELOG.md). Reproducible problems and ideas are welcome in
[GitHub Issues](https://github.com/emotionalKode/LumaView2/issues).
