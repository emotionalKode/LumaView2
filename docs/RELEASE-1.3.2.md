# LumaView2 1.3.2

LumaView2 1.3.2 is an independent Apple Silicon patch release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.3.2` (build `19`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.3.2-macOS-arm64-adhoc.zip`
- Archive size: `1,617,847` bytes
- SHA-256: `a8c0bec87c606711eb0c43b90b0952f265b53855fb43a2989bf8124374b0bf67`

## Drag the glass window anywhere outside image controls

Left-dragging any non-control part of the document window now performs native
window movement. This includes empty glass, the welcome and loading pages,
space outside the displayed bitmap, and the background of the status area.
The titlebar and unified toolbar retain their native window-drag behavior.

The image rectangle is resolved from the current image size, zoom, rotation,
pan center, canvas scale, and viewport. When button-drag zoom is disabled,
left-dragging over the bitmap moves the window. When it is enabled, the
existing button assignment remains authoritative:

- Left is the zoom button: left-drag over the bitmap performs drag zoom.
- Left is the hand button: left-drag over the bitmap performs hand panning.
- Right-button actions are unchanged.

Buttons, PDF navigation, sliders, checkboxes, menus, and other controls keep
their normal click and drag handling. Double-click Fit remains available.

## 中文说明

现在按住左键拖动主看图窗口内任意非控件区域都可以直接移动窗口，包括玻璃空白、
欢迎页、加载页、图片周围留白和状态区域背景；标题栏与统一工具栏继续使用原生拖动。

程序会根据当前缩放、旋转、平移、画布比例和视口计算实际图片矩形。关闭拖动缩放时，
在图片上按住左键拖动会移动窗口；开启时继续遵循现有按键设置：左键为缩放键时缩放，
左键为抓手键时平移。右键操作、双击适合窗口以及各类按钮和表单控件保持不变。

## Validation

The Release executable compiled for arm64 with optimization, whole-module
optimization, strict concurrency, and warnings treated as errors against the
macOS 26 SDK with a macOS 12.0 deployment target. The complete application also
passed x86_64 type checking for the universal project configuration.

Pure policy coverage verifies image bounds, disabled drag zoom, and both
configured left-button roles. The exported archive contains `LumaView2.app` at
its top level, declares version `1.3.2` and build `19`, passes strict deep
ad-hoc signature verification, and matches the published SHA-256 checksum.

This host has Command Line Tools but no full Xcode installation, so Xcode-hosted
tests and physical pointer, macOS 12, and multi-display checks remain manual QA.
