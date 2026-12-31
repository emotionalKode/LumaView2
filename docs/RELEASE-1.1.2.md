# LumaView2 1.1.2

LumaView2 1.1.2 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.2` (build `7`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.2-macOS-arm64-adhoc.zip`
- SHA-256: `945762cf434685daa7c588785befcd1b8c9fcffaa60f9554b61fc73e4743ba95`

## Fix

Update checks now bypass URL cache and send `Cache-Control: no-cache`. This
prevents a release response captured while GitHub was still uploading assets
from keeping the updater in its version-only fallback after the ZIP and
checksum become available.

The 1.1.1 checksum-sidecar fallback and deferred-update retry remain in place.

## Validation

- Built as arm64, version `1.1.2`, build `7`, macOS 12.0 minimum, with a valid
  ad-hoc signature.
- Verified ZIP integrity, SHA-256, bundled version, architecture and minimum
  system; the published arm64 package contains the new no-cache update check.
