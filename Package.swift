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
            url: "https://github.com/beeappie/beeappie-ios/releases/download/1.1.0/BeeAppie.xcframework.zip",
            checksum: "2d91b9f34b54c9258ad040f2776427c54b2bad878d1818059196508205287877"
        ),
        .target(name: "BeeAppiePush", dependencies: ["BeeAppie"]),
        .target(name: "BeeAppieUI", dependencies: ["BeeAppie"]),
    ]
)
