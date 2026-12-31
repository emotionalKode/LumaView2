# LumaView2 1.1.1

LumaView2 1.1.1 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.1` (build `6`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.1-macOS-arm64-adhoc.zip`
- SHA-256: `f8d3b1bfa065c70d4404e50fc80c611ca70fc4d9c0a16f670f07f7727c930382`

## Fixes

- Direct installation now accepts either GitHub’s archive `digest` or a
  matching, repository-scoped `.sha256` release asset. The sidecar response is
  size-bounded and must contain a valid SHA-256 for the selected archive name.
- A deferred version-only result is refreshed when the user chooses to continue,
  allowing a newly published release to become directly installable as soon as
  its ZIP and checksum attachments are ready.

## Validation

- Built with the arm64 Command Line Tools release pipeline, version `1.1.1`,
  build `6`, macOS 12.0 minimum and valid ad-hoc signature.
- Update selection coverage includes API digest, checksum-sidecar fallback,
  invalid digests, wrong repositories, checksum names and malformed sidecars.
- Package signature, architecture, metadata, ZIP integrity and SHA-256 were
  verified after assembly.
