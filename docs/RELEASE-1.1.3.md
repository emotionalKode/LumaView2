# LumaView2 1.1.3

LumaView2 1.1.3 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.3` (build `8`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.3-macOS-arm64-adhoc.zip`
- SHA-256: `02636a7dc3626df7bd4c64a5ddf7a861178fce692aa152a0ef2df25c50938fd3`

## Root-cause fix

The synthesized decoder for `GitHubRelease` previously decoded `tag_name`,
`html_url`, `draft` and `prerelease` but omitted `assets` from its custom
`CodingKeys`. Consequently the optional asset array always stayed `nil`, so no
published ZIP or checksum could ever enable direct installation.

This release includes `assets` in the decoding contract. A real GitHub response
now yields the expected archive, digest and `canInstallDirectly == true`.

The earlier no-cache policy, checksum-sidecar verification and deferred-update
retry remain included.

## Upgrade note

Builds through 1.0.3 contain the decoding bug in their own embedded updater and
cannot repair themselves. One manual replacement with 1.1.3 is required.
Releases after that point can use the corrected direct updater.

## Validation

- Executed the original update model against the live GitHub response: before
  the fix `assets == nil` and `canInstallDirectly == false`; after adding the
  coding key, the selected ZIP and SHA-256 are present and direct installation
  is enabled.
- Built as arm64, version `1.1.3`, build `8`, macOS 12.0 minimum and verified
  ad-hoc signature. ZIP integrity and SHA-256 were checked after packaging.
