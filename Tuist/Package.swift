// swift-tools-version: 6.2
import PackageDescription

#if TUIST
import ProjectDescription

let packageSettings = PackageSettings(
    // Shared runtime state (Factory's container, IssueReporting) must exist once per process, so these link as frameworks.
    productTypes: [
        "FactoryKit": .framework,
        "CustomDump": .framework,
        "IssueReporting": .framework,
        "XCTestDynamicOverlay": .framework,
    ],
    baseSettings: .settings(
        base: [
            "ENABLE_MODULE_VERIFIER": "NO",
            "ENABLE_USER_SCRIPT_SANDBOXING": "NO",
            "SWIFT_EMIT_LOC_STRINGS": "NO",
            "EXCLUDED_ARCHS[sdk=iphonesimulator*]": "x86_64",
        ],
        configurations: [.debug(name: "Debug"), .release(name: "Release")],
    ),
)
#endif

let package = Package(
    name: "WordCache",
    dependencies: [
        .package(url: "https://github.com/hmlongco/Factory", from: "3.5.0"),
        .package(url: "https://github.com/hmlongco/Navigator", from: "2.1.5"),

        .package(url: "https://github.com/pointfreeco/sqlite-data", from: "1.12.0"),
        .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.17.1"),

        .package(url: "https://github.com/open-spaced-repetition/swift-fsrs", from: "6.0.0"),

        .package(url: "https://github.com/RevenueCat/purchases-ios", from: "5.96.0"),

        .package(url: "https://github.com/modelcontextprotocol/swift-sdk", from: "0.12.1"),

        // Transitive; capped to releases at least two weeks old when last updated. Raise with the next update.
        .package(url: "https://github.com/groue/GRDB.swift", "7.11.1"..<"7.12.0"),
        .package(url: "https://github.com/apple/swift-collections", "1.7.6"..<"1.7.7"),

        .package(url: "https://github.com/pointfreeco/swift-custom-dump", from: "1.7.3"),

        // Compile-time string obfuscation (`#Obfuscate`) has no tagged releases.
        .package(url: "https://github.com/Aeastr/SwiftMacros", revision: "a603ec87d17cf6dd7d9d0c1a4289784ca6cae63e"),
    ],
)
