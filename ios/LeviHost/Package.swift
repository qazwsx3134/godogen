// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "LeviHost",
    platforms: [
        .iOS(.v16),
    ],
    products: [
        .library(
            name: "LeviHostApp",
            targets: ["LeviHostApp"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftGodotKit", branch: "main"),
    ],
    targets: [
        .target(
            name: "LeviHostApp",
            dependencies: [
                .product(name: "SwiftGodotKit", package: "SwiftGodotKit"),
            ],
            path: "Sources/LeviHostApp",
            linkerSettings: [
                .linkedLibrary("c++"),
            ]
        ),
    ]
)
