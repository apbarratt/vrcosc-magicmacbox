// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MagicMacBox",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MagicMacBox", targets: ["MagicMacBox"])
    ],
    targets: [
        .executableTarget(name: "MagicMacBox", exclude: ["Assets.xcassets"]),
        .testTarget(name: "MagicMacBoxTests", dependencies: ["MagicMacBox"])
    ]
)
