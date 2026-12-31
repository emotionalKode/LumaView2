# LumaView2 1.1.6

LumaView2 1.1.6 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.6` (build `11`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.6-macOS-arm64-adhoc.zip`
- SHA-256: `9a9ec1303910678cdd0dc715cbac171d66659925c455962de6e0c26b8b56930b`

## Status-bar stability

Switching between images used to change the intrinsic width of the centered
status capsule as filenames, positions, zoom percentages, HDR controls and the
folder-indexing sentence changed. The capsule could therefore move by a few
points on every navigation step.

The status line now uses:

- a responsive outer width determined only by the canvas width;
- a flexible filename region that absorbs different filename lengths;
- fixed cells for folder position and zoom;
- a permanently reserved HDR switch slot, so crossing HDR/SDR neighbours does
  not shift the zoom value;
- a compact ellipsis in the position cell while indexing, while the full
  progress sentence remains in the accessibility label.

## Validation

Built the arm64 app, opened it with the Ultra HDR sample folder, and checked the
new status line during folder indexing. Confirmed the capsule, zoom and HDR
slot stay anchored while the filename and metadata values update.
