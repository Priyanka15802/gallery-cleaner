// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "engine",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .library(name: "engine", targets: ["engine"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "engine",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
                .process("TextFinder.mlpackage"),
                .process("DevanagariLines.mlpackage"),
            ]
        )
    ]
)
