# LumaView2 1.1.10

LumaView2 1.1.10 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.10` (build `15`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.10-macOS-arm64-adhoc.zip`
- Archive size: `1,855,287` bytes
- SHA-256: `59c1dd5825c2964bbbf3f9e5c4d98e441a20a7928e2003cb1cff0d14e4a2ec90`

## Wheel sensitivity

Mouse controls now include a 1–10 **Wheel sensitivity** slider. Level 5 is the
default and preserves the original one-line trigger and 80 ms burst interval.
Lower levels require more wheel travel and wait longer before another switch;
higher levels accept smaller movement and repeat faster. The slider is disabled
while wheel browsing is off, and changing it clears partially accumulated wheel
travel.

## Zoom and hand button roles

The new **Zoom / hand buttons** menu selects which mouse button performs
button-drag zoom:

- **Left zooms · Right grabs** remains the default.
- **Right zooms · Left grabs** swaps the two roles.

Holding the selected zoom button and dragging vertically enlarges or shrinks
the image around the pressed point. The opposite button becomes a hand: after
the activation distance it shows the closed-hand cursor, drags the enlarged
image in the pointer direction, follows the canvas clamps, and restores the
normal cursor on release. It does not open a context menu while the custom
mouse controls are enabled.

Left-button double-click Fit remains available in either layout. Disabling
button-drag zoom restores pass-through behavior for both buttons. The General
settings pane now scrolls when localized mouse controls exceed the available
height.

## Validation

The complete arm64 executable compiled against macOS 12 with strict
concurrency and warnings treated as errors. Pure interaction checks cover
sensitivity thresholds and timing, zoom math, button-role mapping, hand-pan
direction and canvas clamping. An AppKit event-routing harness exercised
synthetic left/right mouse events and verified zoom commits, role swapping,
closed-hand cursor presentation and restoration, disabled pass-through, and
the absence of an unintended zoom commit from the hand button.

All seven localization files passed property-list validation. The exported
bundle was verified for version `1.1.10`, build `15`, bundle identifier, arm64
architecture, macOS 12.0 minimum, absence of absolute build paths, bundled
licenses and translations, and a valid strict ad-hoc signature. ZIP integrity,
archive round-trip contents and SHA-256 were checked.

This host has Command Line Tools but no full Xcode installation, so the hosted
XCTest and XCUITest suites were not run locally. Final physical mouse feel,
multi-display cursor behavior and Monterey hardware acceptance remain manual
QA checks. The release workflow did not replace the locally installed app.
