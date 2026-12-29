// swift-tools-version: 6.0

// Point-Free's swift-perception 2.0.9 without its tests and its IssueReporting dependency. See CHANGES.md.
import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "swift-perception",
    platforms: [.macOS(.v13)],
    products: [.library(name: "Perception", targets: ["Perception"])],
    dependencies: [.package(url: "https://github.com/swiftlang/swift-syntax", "602.0.0"..<"605.0.0")],
    targets: [
        .target(name: "Perception", dependencies: ["PerceptionCore", "PerceptionMacros"]),
        .target(name: "PerceptionCore"),
        .macro(name: "PerceptionMacros", dependencies: [
            .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            .product(name: "SwiftCompilerPlugin", package: "swift-syntax")
        ])
    ],
    swiftLanguageModes: [.v5]
)
for target in package.targets {
    target.swiftSettings = [
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InferIsolatedConformances"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault")
    ]
}
