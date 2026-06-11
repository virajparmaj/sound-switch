# SoundSwitch

SoundSwitch is a local-first native macOS menu bar utility with one job: set your system
output/input once, then send specific apps to a different output. A movie can play on your
monitor while a call stays on your speakers and music goes to a Bluetooth speaker — all from one
Mac, at the same time.

## How it works

SoundSwitch has two parts:

- **System output/input** — the default devices every un-routed app uses (meetings, notifications,
  music). Set with one picker each. This is plain Core Audio default-device switching.
- **App routing** — send one audible app's audio to a *different* output while everything else
  follows the system default. This is the differentiator and runs entirely on the **native macOS
  14.2+ Core Audio process-tap API**. No BlackHole, Loopback, SoundSource, or custom driver is
  required.

Each route taps the chosen app, mutes it on the default device, and plays its audio to the output
you picked via a private aggregate device. You can run several routes at once; stopping a route
un-mutes the app automatically.

### Caveats (per-app output)

Process taps are powerful but have real limits, surfaced in-app behind the ⓘ next to **App
Routing**:

- macOS shows a **one-time audio-permission prompt** the first time a route taps an app.
- Routing adds **slight latency**.
- **DRM-protected audio** (some streaming apps) may be silent when tapped.
- **AirPlay** outputs may misbehave as a route target.

Routing is **process-level, not browser-tab-level** — routing Chrome moves all of Chrome's audio,
not a single tab.

### Out of scope

- **Per-app input.** macOS has no per-app input API, and meeting apps (Zoom, Teams, Google Meet,
  Slack) already pick their own mic in-app — so they don't need a SoundSwitch route. Input is
  system-level only, by design.
- **BlackHole/Loopback/driver integrations.** Not needed for per-app output anymore. BlackHole is
  still detected and shown in Settings for users who route or record with it.

### Profiles

Saved output/input combinations (a power feature in Settings) so a full system setup is one click.

## Build

```sh
swift build --disable-index-store
swift test --disable-index-store                       # full Xcode toolchain
swift run --disable-index-store SoundSwitchCoreChecks  # Command Line Tools only
Scripts/build-app.sh
```

`Scripts/build-app.sh` produces `dist/SoundSwitch.app`. It generates a placeholder icon
(`Scripts/make-icon.swift`) and ad-hoc code-signs the bundle with the hardened runtime and
`Resources/SoundSwitch.entitlements`. Ad-hoc signing needs no paid Apple Developer ID and runs
locally; macOS prompts for audio-capture permission the first time an app route taps an app.

The script defaults to a release build. Use `CONFIGURATION=debug Scripts/build-app.sh` for faster
local packaging.

The `Tests/` target uses XCTest and needs a full Xcode toolchain. On a Command Line Tools-only
install, run `SoundSwitchCoreChecks` for local verification. CI (`.github/workflows/ci.yml`) runs
the build, tests, checks, and `swift format` lint on every push and pull request.

### Distribution

A distributable, notarized build needs a paid Apple Developer ID (not configured in this repo):

```sh
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" Scripts/build-app.sh
ditto -c -k --keepParent dist/SoundSwitch.app dist/SoundSwitch.zip
xcrun notarytool submit dist/SoundSwitch.zip --keychain-profile AC_PASSWORD --wait
xcrun stapler staple dist/SoundSwitch.app
```

## Scope

SoundSwitch is a local-only Core Audio utility. It switches the system default output/input,
routes individual apps to other outputs via the native macOS 14.2+ process-tap API (subject to the
caveats above), and stores profiles locally as JSON. Per-app *input* is intentionally out of scope —
macOS exposes no per-app input API, and meeting apps route their own mic. BlackHole is detected and
shown in Settings but is not required for per-app output.
