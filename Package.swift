// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "VideoEditor",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "VideoEditorCore",
            targets: ["VideoEditorCore"]
        ),
    ],
    targets: [
        .target(
            name: "VideoEditorCore",
            dependencies: [],
            path: "Shared",
            sources: [
                "Models",
                "VideoEngine",
                "ViewModels"
            ]
        ),
    ]
)
