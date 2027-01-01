# LumaView2 1.2.0

LumaView2 1.2.0 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.2.0` (build `16`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.2.0-macOS-arm64-adhoc.zip`
- Archive size: `1,611,881` bytes
- SHA-256: `f7f31256b65b1fa2ee31fb6cd358fa16842358c7059e62058d628af7266959d5`

## Packaging correction

The originally uploaded ZIP preserved the build product directory as
`LumaView.app`, while the direct updater requires the release bundle to be
named `LumaView2.app`. The release archive was repackaged with the expected
top-level bundle name, re-signed ad hoc, and given a new checksum. Application
code, bundled resources, version `1.2.0`, and build `16` did not change.

## macOS 26 Liquid Glass

Transient update and multi-window status overlays now use the native macOS 26
Liquid Glass material. Adjacent overlays are coordinated by the system glass
container, while buttons retain their own pointer feedback and passive status
messages continue to ignore pointer events.

The image canvas, settings forms, about window, menus, alerts, and standard
window controls remain on their established surfaces. On macOS 12–25, the
overlays retain their existing materials, spacing, and behavior. The deployment
target remains macOS 12 and no compatibility override is enabled.

## 中文说明

LumaView2 是一款轻巧的原生 macOS 图片查看器，支持多窗口浏览图片、查看 EXIF
信息、播放动态图片以及阅读 PDF。1.2.0 为更新提示和多窗口打开提示加入
macOS 26 原生液态玻璃材质，同时保留 macOS 12 及以上系统的原有外观和操作方式。

本版本是 Apple Silicon arm64 构建，采用 ad-hoc 签名，未经 Apple 公证。首次打开
如遇系统提示，请按照仓库 README 中的说明操作。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 12.0 deployment target. The exported app passed strict
deep signature verification and declared version `1.2.0`, build `16`, bundle
identifier `com.emotionalkode.lumaview2`, arm64 architecture, macOS 12.0 minimum
system, bundled licenses, and all seven validated localization files. No
absolute build path was found in the executable.

The ZIP was extracted again into a clean directory. The round-tripped app still
passed signature verification, its executable matched the signed input, and
its SHA-256 checksum passed verification.

This host has Command Line Tools but no full Xcode installation, so the hosted
XCTest and XCUITest suites and physical macOS 26 visual checks were not run
locally. The release workflow did not replace the locally installed app.
