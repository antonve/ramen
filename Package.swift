// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Ramen",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "RamenCore"
        ),
        .executableTarget(
            name: "Ramen",
            dependencies: ["RamenCore"]
        ),
        .testTarget(
            name: "RamenCoreTests",
            dependencies: ["RamenCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
