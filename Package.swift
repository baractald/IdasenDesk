// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "IdasenDesk",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "IdasenDesk",
            targets: ["IdasenDesk"]
        )
    ],
    targets: [
        .executableTarget(
            name: "IdasenDesk",
            path: "Sources/IdasenDesk",
            linkerSettings: [
                .linkedFramework("CoreBluetooth"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("AppKit")
            ]
        ),
        .testTarget(
            name: "IdasenDeskTests",
            dependencies: ["IdasenDesk"],
            path: "Tests/IdasenDeskTests"
        )
    ]
)
