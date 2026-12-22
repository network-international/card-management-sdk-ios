// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BinarySmoke",
    platforms: [.iOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/network-international/card-management-sdk-core.git", exact: "0.2.3"),
    ],
    targets: [
        .binaryTarget(name: "NICardManagementSDK", path: "NICardManagementSDK.xcframework"),
        .testTarget(
            name: "BinarySmokeTests",
            dependencies: [
                "NICardManagementSDK",
                .product(name: "NICardManagementSDKCore", package: "card-management-sdk-core"),
            ]
        ),
    ]
)
