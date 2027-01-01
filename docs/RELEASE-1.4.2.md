# LumaView2 1.4.2

LumaView2 1.4.2 is an independent Apple Silicon patch release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.4.2` (build `23`)
- Architecture: `arm64` only
- Minimum system: macOS 13
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.4.2-macOS-arm64-adhoc.zip`
- Archive size: `1,656,862` bytes
- SHA-256: `d8454e292800eb761dfaba8b6c6316e6057b13416797bcd127c48af4c419515a`

## HDR monitoring regression

LumaView2 1.4.1 stopped monitoring HDR when the document was temporarily not
the key window or reported a transient occlusion state. Opening Image
Information, a menu or another temporary key surface could therefore leave a
stale “Display unavailable” result after EDR headroom recovered.

Monitoring now remains active for every visible, non-minimized document window
while the application is active. Key-window and occlusion state no longer
control whether EDR availability is observed. Window activation and display
lifecycle events still invalidate cached Metal drawables and redraw using the
current environment.

## 中文说明

1.4.2 修复 1.4.1 在打开图片信息、菜单或其他临时主窗口后，HDR 一直显示“显示器不可用”
的回归。只要应用活跃且文档窗口可见、未最小化，就会持续检测 EDR headroom；主窗口和
遮挡状态变化时仍会清除缓存并重绘。

## Validation

The arm64 Release executable compiled with whole-module optimization, strict
concurrency, and warnings treated as errors against the macOS 26 SDK with a
macOS 13 deployment target. The complete application also passed x86_64 type
checking. The exported bundle passed strict deep ad-hoc signature verification
after extraction, declares version `1.4.2` and build `23`, and matches the
published SHA-256.

Physical HDR display, popover focus and display wake transitions remain
hardware-dependent manual checks.
