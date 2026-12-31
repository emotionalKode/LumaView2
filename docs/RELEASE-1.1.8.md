# LumaView2 1.1.8

LumaView2 1.1.8 is an independent Apple Silicon release of the fork.
It is **ad-hoc signed and not notarized by Apple**.

- Version: `1.1.8` (build `13`)
- Architecture: `arm64` only
- Minimum system: macOS 12
- Bundle identifier: `com.emotionalkode.lumaview2`
- Archive: `LumaView2-1.1.8-macOS-arm64-adhoc.zip`
- SHA-256: `c38254014757843923e0e69111b955898e73bf331e4b8364edf53ce59816bf9c`

## Restart fix

The previous detached helper waited ten seconds and then swapped the bundles
even if the old process was still alive. With an attached update sheet,
`NSApp.terminate` could be deferred; the helper deleted the backup while the old
binary remained mapped, leaving “Restarting LumaView2…” on screen.

The new helper:

- waits for the parent process to exit;
- sends `TERM`, then `KILL`, and verifies exit before touching the app bundle;
- keeps the backup until a replacement process is observed;
- restores and reopens the previous app when relaunch verification fails.

The application also schedules an independent one-second hard-exit fallback
after `NSApp.terminate`, so an attached sheet cannot keep the old image alive.

## One-time upgrade note

The updater that performs an upgrade is the one embedded in the installed app.
Builds through 1.1.7 still contain the old restart helper. Updating from such a
build to 1.1.8 may therefore still require ending the stalled old process once.
After 1.1.8 is installed, subsequent updates use the corrected helper.

## Validation

The complete arm64 app compiled against macOS 12 with strict concurrency
enabled. Package version, build, signature, ZIP integrity and SHA-256 were
checked. The release workflow did not replace the locally installed app.
