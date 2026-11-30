// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DeskDock",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "DeskDock", targets: ["DeskDock"])
    ],
    targets: [
        .executableTarget(
            name: "DeskDock",
            path: "Sources/DeskDock",
            exclude: ["Resources"]
        )
    ],
    swiftLanguageVersions: [.v5]
)
