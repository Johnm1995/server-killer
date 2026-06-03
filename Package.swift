// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ServerKiller",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "ServerKiller",
            targets: ["ServerKiller"]
        )
    ],
    targets: [
        .executableTarget(
            name: "ServerKiller"
        )
    ]
)
