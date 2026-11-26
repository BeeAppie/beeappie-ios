// swift-tools-version: 5.9
import PackageDescription

// BeeAppie for iOS and macOS: https://beeappie.com/docs
let package = Package(
    name: "BeeAppie",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "BeeAppie", targets: ["BeeAppie"]),
        .library(name: "BeeAppiePush", targets: ["BeeAppiePush"]),
        .library(name: "BeeAppieUI", targets: ["BeeAppieUI"]),
    ],
    targets: [
        .binaryTarget(
            name: "BeeAppie",
            url: "https://github.com/beeappie/beeappie-ios/releases/download/1.0.0/BeeAppie.xcframework.zip",
            checksum: "43f9546853c1f650b0ff94bec0f55b1619c85b25186eecc8982edb800ad0e585"
        ),
        .target(name: "BeeAppiePush", dependencies: ["BeeAppie"]),
        .target(name: "BeeAppieUI", dependencies: ["BeeAppie"]),
    ]
)
