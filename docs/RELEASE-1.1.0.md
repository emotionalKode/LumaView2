# LumaView2 1.1.0

LumaView2 1.1.0 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.0` (build `5`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.0-macOS-arm64-adhoc.zip`
- SHA-256: `2e361621ac4f44981bffab8d1b8c4f69fcf4e21074ff804b6c2164292064acae`

## Highlights

- Displays gain-map and system-supported native HDR still photos through a
  floating-point Metal EDR layer on macOS 15 or later.
- Keeps macOS 12 as the application minimum and falls back to a tone-mapped SDR
  image when HDR is disabled or unavailable.
- Adds a dedicated HDR vector badge to the bottom status bar. Click it to toggle
  HDR; the adjacent `SDR` qualifier appears when the current presentation is
  not enhanced.
- Documents HDR type and effective display state in Image Information.
- Leaves ordinary SDR photos, animated GIF/WebP, PDF, printing and source files
  unchanged.

## Validation

- Built with the Command Line Tools `swiftc` pipeline used for the preceding
  arm64 ad-hoc releases, without requiring a full Xcode installation.
- Verified as Mach-O arm64 with a macOS 12.0 deployment target, version `1.1.0`,
  build `5`, valid ad-hoc signature, and no embedded absolute build path.
- The HDR Core Image pipeline preserved approximately `1.8×` SDR reference
  white in an offscreen pixel test and clamped the SDR comparison below `1.0`.
- A Metal test activated the EDR layer and switched back to the SDR path.
- Physical XDR brightness appearance still requires hardware review on a
  supported display with a genuine HDR photo.
