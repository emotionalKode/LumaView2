# LumaView2 1.3.3

LumaView2 1.3.3 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.3.3` (build `20`)
- Architecture: `arm64` only
- Minimum system: macOS 13
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.3.3-macOS-arm64-adhoc.zip`
- Archive size: `1,650,268` bytes
- SHA-256: `ab70e22567053e34d4852f0a805c2e5fbb41b3b2ab8fd29ee89f555c845d8c43`

## Shortcut settings

Settings now includes a Shortcuts tab for file, browsing, image, and window
commands. Shortcuts can be recorded, cleared, restored individually or all at
once, and replaced explicitly after a conflict. Bindings persist in a versioned
UserDefaults payload; invalid data falls back to defaults. Fixed macOS and
application shortcuts remain protected.

## Settings appearance

The wheel sensitivity, canvas padding, and window size controls now use compact
native sliders that fit their settings rows without changing ranges or
behavior.

## Centered Move to Trash button

The document toolbar includes a native Move to Trash item centered with
AppKit's `centeredItemIdentifiers`. It uses system glass, hover and press
feedback, validation, and overflow behavior. A non-template SF Symbol keeps the
trash icon red when enabled.

## Platform and documentation

The application and tests now target macOS 13 or later. Packaging checks,
installer artwork, social-preview copy, and release documentation use the same
minimum version. The English, Simplified Chinese, and Japanese READMEs now
contain only LumaView2 product information and the required derivative and
license attribution.

## 中文说明

1.3.3 新增可持久化的快捷键设置选项卡、紧凑的原生滑块，以及真正位于窗口中央的原生
红色垃圾桶工具栏按钮。最低支持系统提升到 macOS 13，并同步更新打包与说明文档。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 13.0 deployment target. The complete application also
passed x86_64 type checking. The exported app passed strict deep signature
verification, declared version `1.3.3`, build `20`, and macOS 13.0 minimum, and
contained all seven validated localizations.

The packaging script suite passed all 13 tests. A temporary build was launched
and visually checked for the four settings sections, compact sliders, shortcut
recording, and the centered red trash button with native hover behavior.

Xcode-hosted XCTest/XCUITest and physical Intel hardware checks remain manual
because this host has Command Line Tools without a full Xcode installation.
