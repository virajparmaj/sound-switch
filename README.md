# SoundSwitch

SoundSwitch is a local-first native macOS menu bar utility for switching audio input/output devices and saving quick audio profiles.

## Technical reality: per-app routing

The current MVP switches the macOS default output/input devices. That means selecting an AirPlay TV routes system output there for every app using the default device.

The target use case is more specific:

- Chrome movie audio -> Ishita's TV / AirPlay TV
- Other apps, notifications, Spotify, and system audio -> MacBook Pro Speakers or headphones
- Input -> MacBook Pro Microphone

SoundSwitch cannot do that by simply setting CoreAudio's default output device. CoreAudio exposes public properties for the system default output, system-sound output, and default input, but those are system/device-level settings, not a per-app output selector.

macOS 14.2+ does expose Core Audio process taps. A future SoundSwitch backend can potentially capture and mute a process such as Chrome, then play that captured stream to another output device while the system default remains speakers. That is not the same as asking macOS to route a single app or tab to a different device, and it is process-level, not browser-tab-level. It may also have latency, permission, AirPlay, and protected-content limitations.

BlackHole is useful as a virtual audio device, but BlackHole alone does not make Chrome choose a different output. It needs to be paired with a routing backend, a process tap bridge, Loopback/SoundSource-style software, or a custom audio driver.

### Roadmap

MVP:

- Switch system output.
- Switch system input.
- Save/apply profiles.
- Detect AirPlay, Bluetooth, virtual, aggregate, and Multi-Output devices.
- Detect BlackHole.
- Detect active CoreAudio output processes and show that per-app routing is not active.

Advanced:

- Per-app routing only when a virtual routing backend is available, or by adding an experimental macOS 14.2+ process-tap bridge.
- Movie Split Mode: Chrome/movie process audio to TV, everything else to speakers.
- Optional BlackHole/Loopback/custom-driver integrations.
- Clear warnings for process-level limits, tab-level limits, permissions, and latency.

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
locally; macOS prompts for audio-capture permission the first time experimental Movie Split Mode
taps an app.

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

The MVP uses CoreAudio for system input/output switching, stores profiles locally as JSON, and detects BlackHole 2ch when it is visible to macOS. It does not claim true per-app audio routing, because macOS does not expose a reliable public API for that without a driver/helper layer.
