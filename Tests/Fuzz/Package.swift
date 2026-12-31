// swift-tools-version: 6.4

// The fuzz targets of this package, in a package of their own so that no user of it resolves or builds them. The
// shared CI workflow of rule-codes/.github builds and runs every target under Sources, with the address sanitizer
// and libFuzzer, from the seeds in Fixtures/<target>.

import PackageDescription

let names = ["Fuzz XML", "Fuzz XML Reader"]

let package = Package(
    name: "fuzz",
    platforms: [.macOS(.v27)],
    dependencies: [
        .package(path: "../.."),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
    ],
    targets: [
        .target(
            name: "Fuzz Support",
            path: "Support"
        )
    ] + names.map { name in
        .executableTarget(
            name: name,
            dependencies: [
                "Fuzz Support",
                .product(name: "Memory Peak Test Support", package: "memory"),
                .product(name: "W3C XML", package: "w3c-xml"),
                .product(name: "Byte", package: "byte"),
            ],
            path: "Sources/\(name)",
            // libFuzzer holds main; the target gives it LLVMFuzzerTestOneInput. It is linked here and not by
            // `swift build --sanitize=fuzzer`, which also links it into the macro plugins of the build.
            swiftSettings: [.unsafeFlags(["-parse-as-library"])],
            linkerSettings: [.unsafeFlags(["-sanitize=fuzzer"])]
        )
    },
    swiftLanguageModes: [.v6]
)
