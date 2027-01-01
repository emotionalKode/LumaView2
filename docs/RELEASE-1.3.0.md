# LumaView2 1.3.0

LumaView2 1.3.0 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.3.0` (build `17`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.3.0-macOS-arm64-adhoc.zip`
- Archive size: `1,616,545` bytes
- SHA-256: `6e491d44a2f1d37254195e3f5c66b9ddd2de31acc40c5140d758ceba244c1478`

## Full-interface Liquid Glass

The document window, Settings, and About window now place their complete
content surfaces over native macOS 26 `NSGlassEffectView`. The windows use
transparent AppKit backing so the glass can sample and refract the desktop and
windows behind LumaView. The displayed image remains sharp and is never
processed by the glass material.

The bottom image and PDF status controls and the navigation-boundary notice now
use native glass surfaces. Standard buttons, pickers, sheets, menus, alerts,
and the unified toolbar retain their system-provided liquid-glass appearances.
On macOS 12–25, the original opaque windows and material capsules remain
unchanged.

## 中文说明

1.3.0 将主看图窗口、设置窗口和关于窗口的整个内容框架升级为 macOS 26 原生液态玻璃。
桌面和后方窗口会透过玻璃产生折射，实际显示的图片则保持清晰且不会应用模糊材质。

图片与 PDF 底部状态控制区及浏览边界提示也已改用原生玻璃。旧系统继续保持原有不透明
窗口和材质，最低支持版本仍为 macOS 12。本构建仅支持 Apple Silicon，采用 ad-hoc
签名且未经 Apple 公证。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 12.0 deployment target. A temporary build using the
same source was launched on macOS 27.3.1 and visually confirmed to render the
full document window with the native glass background.

The exported archive has `LumaView2.app` as its only top-level application
bundle, matching the direct updater contract. It declares version `1.3.0`,
build `17`, bundle identifier `com.emotionalkode.lumaview2`, arm64 architecture,
and macOS 12.0 minimum. The app passed strict deep signature verification and
contains the native `NSGlassEffectView` class. ZIP extraction, executable
identity, bundled licenses, localization files, and SHA-256 were verified.

This host has Command Line Tools but no full Xcode installation, so the hosted
XCTest and XCUITest suites were not run locally. Physical Intel, macOS 12–25
compatibility, multi-display, and Reduce Transparency checks remain manual QA.
