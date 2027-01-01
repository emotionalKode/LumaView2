# LumaView2 1.4.1

LumaView2 1.4.1 is an independent Apple Silicon patch release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.4.1` (build `22`)
- Architecture: `arm64` only
- Minimum system: macOS 13
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.4.1-macOS-arm64-adhoc.zip`
- Archive size: `1,656,733` bytes
- SHA-256: `5fb09bf137cdc34ad58d53732401c519e10fa1a1859da196d987b77029b6855a`

## Reliable HDR activation

Some displays report no EDR headroom briefly after launch, wake, application
activation, or an HDR mode transition. LumaView2 now monitors only that
availability threshold while an HDR-enabled image is shown in the active,
visible key document window. It automatically redraws when the display becomes
EDR-capable and falls back to SDR when enhanced headroom disappears.

HDR Metal drawable caches are invalidated after display and window lifecycle
changes so the next draw samples the live environment. Monitoring stops for
inactive, occluded or minimized windows, avoiding background wakeups. Workspace
notifications are registered without duplication, and background HDR windows
no longer react to application-wide display events.

## 中文说明

1.4.1 修复显示器在启动、唤醒、应用激活或 HDR 模式切换后暂时未提供 EDR headroom 时，
开关状态变化但画面亮度不变的问题。显示能力恢复或降回 SDR 时会自动重绘；监控只在活跃、
可见且为主窗口的 HDR 文档中运行，后台或最小化窗口不会持续唤醒。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 13.0 deployment target. The complete application also
passed x86_64 type checking. HDR availability threshold and monitor transition
tests were added for unavailable-to-available, available-to-SDR, unchanged
threshold, and stopped-monitor cases.

The archive contains `LumaView2.app` at its top level, passes strict deep ad-hoc
signature verification after extraction, declares version `1.4.1`, build `22`,
and matches the published SHA-256 checksum. Physical HDR display, wake and
external-display transition checks remain hardware-dependent manual validation.
