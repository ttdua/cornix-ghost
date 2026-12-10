// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "CornixGhost",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "CornixGhost",
            path: "Sources/CornixGhost",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedLibrary("sqlite3"),
            ]
        ),
        // `swift test`: the parts that need no keyboard, window or network.
        .testTarget(
            name: "CornixGhostTests",
            dependencies: ["CornixGhost"],
            path: "Tests/CornixGhostTests"
        ),
    ]
)
