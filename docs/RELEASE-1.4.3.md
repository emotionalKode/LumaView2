# LumaView2 1.4.3

LumaView2 1.4.3 is an independent Apple Silicon patch release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.4.3` (build `24`)
- Architecture: `arm64` only
- Minimum system: macOS 13
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.4.3-macOS-arm64-adhoc.zip`
- Archive size: `1,656,859` bytes
- SHA-256: `ad707ee3e3b599d857a2d2aa705b80205b8e8dd141afd02e99f6b10b17f4f2b5`

## HDR capability bootstrap

Version 1.4.2 checked the current EDR headroom before enabling a Metal EDR
layer. macOS defines that value to exceed 1.0 only after a render context has
requested EDR, creating a cycle in which capable displays could remain stuck on
“Display unavailable.”

LumaView2 now determines display capability from the screen's potential EDR
headroom. When an active HDR image is drawn, the Metal layer requests extended
dynamic range and QuartzCore automatically maps it against the live display
headroom. The current headroom is no longer a prerequisite for requesting EDR.

## 中文说明

1.4.3 修复具备 EDR 能力的显示器被错误显示为“显示器不可用”的问题。程序改用屏幕
EDR 潜力值判断设备能力，在绘制 HDR 图片时请求扩展动态范围，再由系统根据实时显示
headroom 自动映射，不再形成先把当前 headroom 作为启用前置条件的循环。

## Validation

The arm64 Release executable compiled with whole-module optimization, strict
concurrency, and warnings treated as errors against the macOS 26 SDK with a
macOS 13 deployment target. The application also passed x86_64 type checking.
The exported bundle passed strict deep ad-hoc signature verification after ZIP
round-trip, declares version `1.4.3` and build `24`, and matches the published
SHA-256. Physical HDR output remains hardware-dependent manual validation.
