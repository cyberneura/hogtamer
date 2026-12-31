// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "Hogtamer",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "HogtamerCore", targets: ["HogtamerCore"]),
        .executable(name: "hogtamer", targets: ["HogtamerCLI"]),
        .executable(name: "hogtamer-app", targets: ["HogtamerApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .target(name: "HogtamerCore"),
        .executableTarget(
            name: "HogtamerCLI",
            dependencies: ["HogtamerCore"]
        ),
        .executableTarget(
            name: "HogtamerApp",
            dependencies: [
                "HogtamerCore",
                .product(name: "Sparkle", package: "Sparkle")
            ],
            exclude: ["Info.plist"],
            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Sources/HogtamerApp/Info.plist",
                    // Where make-app.sh puts Sparkle.framework.
                    "-Xlinker", "-rpath",
                    "-Xlinker", "@executable_path/../Frameworks"
                ])
            ]
        ),
        .testTarget(
            name: "HogtamerCoreTests",
            dependencies: ["HogtamerCore"]
        )
    ]
)
