// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SwipeNotch",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftTerm.git", exact: "1.20.0")
    ],
    targets: [
        .executableTarget(name: "SwipeNotch", dependencies: [
            .product(name: "SwiftTerm", package: "SwiftTerm")
        ]),
        .testTarget(name: "SwipeNotchTests", dependencies: ["SwipeNotch"])
    ],
    swiftLanguageModes: [.v5]
)
