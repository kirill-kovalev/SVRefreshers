// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SVRefreshers",
    platforms: [
        .iOS(.v12)
    ],
    products: [
        .library(
            name: "SVRefreshers",
            targets: ["SVRefreshers"]
        )
    ],
    targets: [
        .target(
            name: "SVRefreshers",
            path: "SVRefreshers"
        ),
        .testTarget(
            name: "SVRefreshersTests",
            dependencies: ["SVRefreshers"],
            path: "Tests/SVRefreshersTests"
        )
    ]
)
