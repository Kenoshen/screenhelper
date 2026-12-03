// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScreenHelper",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0"),
    ],
    targets: [
        .target(name: "ScreenHelperCore"),
        .executableTarget(
            name: "ScreenHelper",
            dependencies: [
                "ScreenHelperCore",
                .product(name: "Sparkle", package: "Sparkle"),
            ]
        ),
        .testTarget(
            name: "ScreenHelperCoreTests",
            dependencies: ["ScreenHelperCore"]
        ),
    ]
)
