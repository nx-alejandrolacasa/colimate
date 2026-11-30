// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Colimate",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(
            name: "Colimate",
            path: "Sources/Colimate"
        ),
        .testTarget(
            name: "ColimateTests",
            dependencies: ["Colimate"],
            path: "Tests/ColimateTests"
        ),
    ]
)
