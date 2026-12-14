// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "DJVis",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "DJVisCore"),
        .executableTarget(name: "DJVis", dependencies: ["DJVisCore"]),
        .testTarget(name: "DJVisCoreTests", dependencies: ["DJVisCore"]),
    ],
    swiftLanguageModes: [.v5]
)
