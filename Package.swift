// swift-tools-version: 5.9
import PackageDescription

let corePackageIdentity = "card-management-sdk-core"

let package = Package(
    name: "NICardManagementSDK",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "NICardManagementSDK",
            targets: ["NICardManagementSDK"]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/network-international/card-management-sdk-core.git",
            exact: "0.2.3"
        ),
    ],
    targets: [
        .target(
            name: "NICardManagementSDK",
            dependencies: [
                .product(name: "NICardManagementSDKCore", package: corePackageIdentity),
            ],
            path: "CardManagementSDK",
            exclude: [
                "CardManagementSDK.h",
                "CardManagementSDK.docc",
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
                .process("Source/Utils/Assets.xcassets"),
                .process("Source/Views/CardDetails/CardDetailsViewController.xib"),
                .process("Source/Views/ChangePin/ChangePinViewController.xib"),
                .process("Source/Views/Pin/PinView.xib"),
                .process("Source/Views/Pin/SetPinViewController.xib"),
                .process("Source/Views/VerifyPin/VerifyPinViewController.xib"),
                .process("Source/Views/ViewPin/NIViewPinView.xib"),
            ]
        ),
        .testTarget(
            name: "CardManagementSDKTests",
            dependencies: ["NICardManagementSDK"],
            path: "CardManagementSDKTests"
        ),
    ]
)
