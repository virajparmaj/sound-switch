// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SoundSwitch",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "SoundSwitchCore",
            targets: ["SoundSwitchCore"]
        ),
        .executable(
            name: "SoundSwitch",
            targets: ["SoundSwitch"]
        ),
        .executable(
            name: "SoundSwitchCoreChecks",
            targets: ["SoundSwitchCoreChecks"]
        )
    ],
    targets: [
        .target(
            name: "SoundSwitchCore"
        ),
        .target(
            name: "SoundSwitchTestSupport",
            dependencies: ["SoundSwitchCore"]
        ),
        .executableTarget(
            name: "SoundSwitch",
            dependencies: ["SoundSwitchCore"]
        ),
        .executableTarget(
            name: "SoundSwitchCoreChecks",
            dependencies: ["SoundSwitchCore", "SoundSwitchTestSupport"],
            path: "Checks/SoundSwitchCoreChecks"
        ),
        .testTarget(
            name: "SoundSwitchCoreTests",
            dependencies: ["SoundSwitchCore", "SoundSwitchTestSupport"]
        ),
        .testTarget(
            name: "SoundSwitchTests",
            dependencies: ["SoundSwitch"]
        )
    ],
    swiftLanguageModes: [.v6]
)
