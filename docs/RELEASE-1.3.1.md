# LumaView2 1.3.1

LumaView2 1.3.1 is an independent Apple Silicon patch release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.3.1` (build `18`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.3.1-macOS-arm64-adhoc.zip`
- Archive size: `1,616,417` bytes
- SHA-256: `a9d47333e8bf715da3cbdc34ce5bc1e57ae5039d16ce086ef98ca430ca59c174`

## Glass titlebar and toolbar

LumaView2 1.3.0 moved the SwiftUI content background to glass while making the
AppKit window transparent. Because the titlebar and unified toolbar sit outside
that SwiftUI content area, the top of the window could become completely
transparent.

Version 1.3.1 places one native `NSGlassEffectView` behind the complete AppKit
window frame. The traffic lights, titlebar, unified toolbar, page content, and
window corner clipping now share the same continuous glass surface. The
SwiftUI content area no longer paints a second glass layer.

## 中文说明

1.3.1 修复了 1.3.0 中标题栏和统一工具栏完全透明的问题。唯一的原生玻璃层现在位于
整个 AppKit 窗口框架最底层，因此窗口顶部与下方内容区共享同一块连续液态玻璃，
并且不会叠加两层模糊材质。应用版本、功能范围和最低 macOS 12 要求没有改变。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 12.0 deployment target. A temporary build was launched
on macOS 27.3.1 and visually confirmed to render the titlebar and unified
toolbar on a continuous glass band above the content area.

The exported app declares version `1.3.1`, build `18`, bundle identifier
`com.emotionalkode.lumaview2`, arm64 architecture, and macOS 12.0 minimum. Its
archive contains `LumaView2.app` at the top level, passes strict deep signature
verification, and matches the published SHA-256 checksum.

This host has Command Line Tools but no full Xcode installation, so hosted
XCTest/XCUITest and physical Intel or Intel-era macOS checks remain manual QA.
