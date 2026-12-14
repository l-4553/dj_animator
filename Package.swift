// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "DJAnimator",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "DJAnimatorCore"),
        .executableTarget(name: "DJAnimator", dependencies: ["DJAnimatorCore"]),
        .testTarget(name: "DJAnimatorCoreTests", dependencies: ["DJAnimatorCore"]),
    ],
    swiftLanguageModes: [.v5]
)
