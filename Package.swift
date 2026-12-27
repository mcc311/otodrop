// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "OtoDrop",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "OtoDrop"),
        .testTarget(name: "OtoDropTests", dependencies: ["OtoDrop"]),
    ]
)
