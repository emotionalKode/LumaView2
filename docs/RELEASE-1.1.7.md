# LumaView2 1.1.7

LumaView2 1.1.7 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.7` (build `12`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.7-macOS-arm64-adhoc.zip`
- SHA-256: `feb09cf4d1f9471c3a0fe36a95829d629884ea2acf9d26fae39a1cc61c656dad`

## Live zoom percentage

Trackpad magnification now publishes a transient zoom value for each gesture
event. The status line calculates its absolute image percentage from that live
value, so the number changes while the fingers move instead of waiting for the
gesture to end.

The transient value does not commit browser zoom or restart image decoding.
Release commits the final zoom, cancellation restores the pre-gesture value,
and the status line stays visible while magnification is active.

## Validation

The complete arm64 application compiled against macOS 12 with strict
concurrency enabled. Package version, build number, architecture, ad-hoc
signature, ZIP integrity and SHA-256 were verified. The local installed app was
not replaced by this release workflow.
