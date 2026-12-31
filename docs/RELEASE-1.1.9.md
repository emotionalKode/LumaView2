# LumaView2 1.1.9

LumaView2 1.1.9 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.9` (build `14`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.9-macOS-arm64-adhoc.zip`
- Archive size: `1,837,636` bytes
- SHA-256: `a28dd83888899526edcc0a8ee48dcae53614b50f3919add2437fdf13a7cc064b`

## Mouse controls

The viewer now supports two optional mouse actions, both enabled by default:

- Roll an ordinary mouse wheel down for the next image and up for the previous
  image. This works at fit zoom and while enlarged; a short burst interval
  prevents one detent from skipping several files.
- Hold the left mouse button on the canvas and drag up to enlarge or down to
  shrink. Zoom stays anchored to the pressed image point where possible and
  remains within the existing 15%–1200% range.

The settings window has a dedicated **Mouse controls** section under General
with an independent switch for each action. Its labels and help text are
localized in English, Simplified Chinese, French, Russian, Spanish, Japanese
and Korean.

Existing trackpad swipes, pinch zoom, momentum panning and double-click Fit are
unchanged. Turning wheel navigation off restores coarse-wheel panning for an
enlarged image; turning left-drag zoom off leaves double-click Fit available.

## Validation

The complete arm64 executable compiled against macOS 12 with strict
concurrency and warnings treated as errors. The pure interaction harness covers
wheel direction, burst debouncing, upward enlargement, downward shrinking and
zoom limits; all seven localization files passed property-list validation.

The exported app bundle was verified for version `1.1.9`, build `14`, bundle
identifier, arm64 architecture, macOS 12.0 minimum, absence of absolute build
paths, bundled licenses and translations, and a valid strict ad-hoc signature.
ZIP integrity, archive round-trip contents and SHA-256 were checked.

This host has Command Line Tools but no full Xcode installation, so the hosted
XCTest and XCUITest suites were not run locally. Final physical mouse feel and
Monterey hardware acceptance remain manual QA checks. The release workflow did
not replace the locally installed app.
