// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SoundByte",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    targets: [
        .executableTarget(
            name: "SoundByte",
            path: "SoundByte/SoundByte"
        )
    ]
)

