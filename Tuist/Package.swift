// swift-tools-version: 6.0
import PackageDescription

#if TUIST
    import struct ProjectDescription.PackageSettings

    let packageSettings = PackageSettings(
        // Customize the product types for specific package product
        // Default is .staticFramework
        // productTypes: ["Alamofire": .framework,]
        productTypes: [:]
    )
#endif

let package = Package(
    name: "WordCache",
    dependencies: [
        .package(url: "https://github.com/hmlongco/Factory", from: "2.5.3"),
        .package(url: "https://github.com/markiv/SwiftUI-Shimmer", from: "1.5.1"),
        .package(url: "https://github.com/hmlongco/Navigator", from: "1.4.3"),
        .package(url: "https://github.com/pointfreeco/sqlite-data", from: "1.4.0"),
        .package(url: "https://github.com/EmergeTools/Pow", from: "1.0.0"),
        .package(url: "https://github.com/Aeastr/UniversalGlass", from: "1.0.0"),
        .package(url: "https://github.com/siteline/swiftui-introspect", from: "26.0.0")
    ]
)
