// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PrismoEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PrismoEngine", targets: ["PrismoEngine"])
    ],
    targets: [
        .target(name: "PrismoEngine"),
        .testTarget(name: "PrismoEngineTests", dependencies: ["PrismoEngine"])
    ]
)
