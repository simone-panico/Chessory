// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "StockfishEngine",
    platforms: [.iOS(.v26), .macOS(.v26), .tvOS(.v26)],
    products: [
        .library(name: "StockfishEngine", targets: ["StockfishEngine"]),
    ],
    targets: [
        .target(
            name: "CStockfish",
            exclude: [
                "Stockfish/src/main.cpp",
                "Stockfish/src/universal",
                "Stockfish/src/Makefile",
                "Stockfish/src/incbin/UNLICENCE",
            ],
            sources: ["Stockfish/src", "Bridge.cpp"],
            cxxSettings: [
                .headerSearchPath("Stockfish/src"),
                .define("NDEBUG"),
                .define("NNUE_EMBEDDING_OFF"),
                .define("IS_64BIT"),
                .define("USE_POPCNT"),
                .define("USE_NEON", to: "8"),
                .define("USE_NEON_DOTPROD"),
                .unsafeFlags([
                    "-O3",
                    "-march=armv8.2-a+dotprod",
                    "-fno-exceptions",
                    "-funroll-loops",
                    "-fconstexpr-steps=500000000",
                ]),
            ]
        ),
        .target(
            name: "StockfishEngine",
            dependencies: ["CStockfish"],
            resources: [.copy("Network")]
        ),
        .testTarget(
            name: "StockfishEngineTests",
            dependencies: ["StockfishEngine"]
        ),
    ],
    cxxLanguageStandard: .cxx17
)
