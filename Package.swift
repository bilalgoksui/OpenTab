// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OpenTab",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "OpenTab",
            path: "Sources/OpenTab"
        )
    ]
)
