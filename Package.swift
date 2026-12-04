// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "w3c-xml",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "W3C XML", targets: ["W3C XML"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/w3c", branch: "main"),
        .package(url: "https://github.com/rule-codes/machine", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cursor", branch: "main", traits: ["Collection"]),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/parser",
            branch: "main",
            traits: ["Append", "CollectionLeaves", "IteratorLeaves", "Map", "Product", "Skip", "Collection", "Either", "Iterator"]
        ),
        .package(
            url: "https://github.com/rule-codes/parser-machine",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/binary",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/ascii",
            branch: "main",
            traits: ["Parser"]
        ),
    ],
    targets: [
        .target(
            name: "W3C XML",
            dependencies: [
                .product(name: "W3C", package: "w3c"),
                .product(name: "Machine", package: "machine"),
                .product(
                    name: "Standard Library Extensions",
                    package: "standard-library-extensions"
                ),
                .product(name: "Parser", package: "parser"),
                .product(name: "Machine Parser", package: "parser-machine"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Binary", package: "binary"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cursor", package: "cursor"),
            ]
        ),
        .testTarget(
            name: "W3C XML Tests",
            dependencies: [
                .target(name: "W3C XML"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
