# LumaView2 1.1.5

LumaView2 1.1.5 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.5` (build `10`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.5-macOS-arm64-adhoc.zip`
- SHA-256: `cf4d4ccdc3abceeabfb66bef3643efbb90f1dcb0ba18c4058d2f8b60a6874958`

## HDR switch behavior

- A recognized HDR photo shows only the `HDR` badge in the bottom status bar.
- With the HDR preference on, the badge is bright and the enhanced renderer is
  requested.
- Clicking the badge turns the preference off, immediately switches the photo
  to its SDR rendering, and dims the badge. Clicking again restores HDR.
- No `SDR` text is shown beside the icon.

The preference remains shared across photos and windows. On an SDR-only
display the switch still reflects the user’s choice, while the renderer
continues to enforce the physical display’s SDR limit.

## Validation

Opened a real Ultra HDR JPEG in the packaged arm64 app. Confirmed the bright
default state, clicked off to observe `Value: 关` and the dim badge without an
adjacent SDR label, then clicked on again to restore `Value: 开` and the bright
badge.
