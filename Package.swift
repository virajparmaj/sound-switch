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
        .executableTarget(
            name: "SoundSwitch",
            dependencies: ["SoundSwitchCore"]
        ),
        .executableTarget(
            name: "SoundSwitchCoreChecks",
            dependencies: ["SoundSwitchCore"],
            path: "Checks/SoundSwitchCoreChecks"
        ),
        .testTarget(
            name: "SoundSwitchCoreTests",
            dependencies: ["SoundSwitchCore"]
        )
    ],
    swiftLanguageModes: [.v5]
)
