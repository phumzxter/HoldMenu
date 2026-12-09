// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HoldMenu",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "HoldMenu", path: "Sources/HoldMenu")
    ]
)
