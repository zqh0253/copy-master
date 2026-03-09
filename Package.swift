// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "CopyMaster",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "CopyMaster",
            path: "CopyMaster",
            exclude: ["Info.plist"],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("AppKit"),
            ]
        )
    ]
)
