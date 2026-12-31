# LumaView2 1.1.4

LumaView2 1.1.4 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.4` (build `9`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.4-macOS-arm64-adhoc.zip`
- SHA-256: `523ff226a562899d5fbe67567dbab8453d692da22c1439a8d12a355405f26956`

## Fix

The HDR status control was present and accessible, but its loose SVG image was
not loaded by SwiftUI in the Command Line Tools package. The badge is now drawn
directly from SwiftUI text, shape and border primitives, so no asset catalog or
loose SVG lookup is required.

## Validation

Opened `Ultra_HDR_Samples_Originals_03.jpg` in the packaged arm64 application.
The photo was classified as gain-map HDR and the bottom status bar displayed the
visible clickable `HDR` badge. The machine’s current display reported the SDR
fallback, so the badge was accompanied by `SDR` as designed.

The archive was also verified for version `1.1.4`, build `9`, arm64, macOS 12
minimum, ad-hoc signature and SHA-256 integrity.
