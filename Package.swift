// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MedAIx-iOS",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // An xtool project should contain exactly one library product,
        // representing the main app.
        .library(
            name: "MedAIx_iOS",
            targets: ["MedAIx_iOS"]
        ),
    ],
    targets: [
        .target(
            name: "MedAIx_iOS",
            exclude: [
                "Resources/Brand/Assets.xcassets",
            ],
            resources: [
                .process("Resources"),
            ]
        ),
    ]
)
