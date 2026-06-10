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
swift run --disable-index-store SoundSwitchCoreChecks
Scripts/build-app.sh
```

The app bundle is generated at `dist/SoundSwitch.app`.
The bundle script defaults to a debug build for fast local packaging with Command Line Tools. Use `CONFIGURATION=release Scripts/build-app.sh` when you want an optimized binary.

The `Tests/` target uses XCTest and is intended for a full Xcode toolchain. On a Command Line Tools-only install, run `SoundSwitchCoreChecks` for local verification.

## Scope

The MVP uses CoreAudio for system input/output switching, stores profiles locally as JSON, and detects BlackHole 2ch when it is visible to macOS. It does not claim true per-app audio routing, because macOS does not expose a reliable public API for that without a driver/helper layer.
