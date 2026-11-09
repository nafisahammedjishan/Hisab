// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Hishab",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "Hishab",
            targets: ["Hishab"]
        ),
    ],
    targets: [
        .target(
            name: "Hishab",
            dependencies: [],
            path: "Sources/Hishab",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny"),
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "HishabTests",
            dependencies: ["Hishab"],
            path: "Tests/HishabTests"
        ),
    ]
)

