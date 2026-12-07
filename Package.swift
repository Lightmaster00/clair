// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Clair",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Clair",
            path: "Sources/Clair",
            linkerSettings: [
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "ClairTests",
            dependencies: ["Clair"],
            path: "Tests/ClairTests"
        ),
    ]
)
