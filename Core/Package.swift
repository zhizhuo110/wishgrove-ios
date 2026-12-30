// swift-tools-version:5.8
import PackageDescription

let package = Package(
    name: "WishgroveCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "WishgroveCore", targets: ["WishgroveCore"])
    ],
    targets: [
        .target(name: "WishgroveCore"),
        .testTarget(name: "WishgroveCoreTests", dependencies: ["WishgroveCore"])
    ]
)
