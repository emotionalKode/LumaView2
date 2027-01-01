# LumaView2 1.4.0

LumaView2 1.4.0 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.4.0` (build `21`)
- Architecture: `arm64` only
- Minimum system: macOS 13
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.4.0-macOS-arm64-adhoc.zip`
- Archive size: `1,653,523` bytes
- SHA-256: `8f55b540dd8b88a61278e237dd53ba37243022b00f03fb5322d8bb028a664219`

## Move to Trash experience

The red Move to Trash button is grouped with the right-side native toolbar
controls, immediately before Image Information. It keeps native glass, hover,
press, validation and overflow behavior.

Every delete request now requires explicit confirmation. A previously saved
acceptance preference cannot skip the prompt.

After confirmation, the displayed image fades and scales to 96% over 160 ms
before the file operation removes it. With Reduce Motion enabled, only a
140 ms fade is used. After a successful move, the configured macOS alert sound
plays and the existing next-image transition is reused. Failure restores the
image without playing a success sound.

## 中文说明

1.4.0 将红色垃圾桶按钮放在右侧原生工具栏组，并改为每次删除都重新确认。确认后图片
以 160 ms 淡出和轻微缩小表示移除；开启“降低动态效果”时只淡出。文件成功进入废纸篓后
播放用户设置的 macOS 提示音，失败时恢复图片。最低系统保持 macOS 13。

## Validation

The arm64 Release executable compiled with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 13.0 deployment target. The app declares version
`1.4.0`, build `21`, bundle identifier `com.emotionalkode.lumaview2`, and
macOS 13.0 minimum. It passed strict deep ad-hoc signature verification after
round-tripping through the final ZIP, and matches the published SHA-256.

Packaging tests passed, and the native centered/right-side toolbar behavior,
shortcut settings, compact sliders, and permanent confirmation flow were
covered by source checks or manual temporary-build validation. Xcode-hosted
XCTest/XCUITest and physical macOS 13 Intel hardware remain manual checks.
