// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScreenHelper",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "ScreenHelperCore"),
        .executableTarget(
            name: "ScreenHelper",
            dependencies: ["ScreenHelperCore"]
        ),
        .testTarget(
            name: "ScreenHelperCoreTests",
            dependencies: ["ScreenHelperCore"]
        ),
    ]
)
