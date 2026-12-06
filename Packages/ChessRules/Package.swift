// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "ChessRules",
    platforms: [.iOS(.v26), .macOS(.v26), .tvOS(.v26)],
    products: [
        .library(name: "ChessRules", targets: ["ChessRules"]),
    ],
    dependencies: [
        .package(url: "https://github.com/simone-panico/ChessnutKit", from: "1.0.0"),
    ],
    targets: [
        .target(
            name: "ChessRules",
            dependencies: [
                .product(name: "ChessnutProtocol", package: "ChessnutKit"),
            ]
        ),
        .testTarget(
            name: "ChessRulesTests",
            dependencies: [
                "ChessRules",
                .product(name: "ChessnutProtocol", package: "ChessnutKit"),
            ]
        ),
    ]
)
