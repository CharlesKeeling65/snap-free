// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SnapFreePackages",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "Core", targets: ["Core"]),
        .library(name: "System", targets: ["SnapSystem"]),
        .library(name: "SnapVision", targets: ["SnapVision"]),
        .library(name: "Context", targets: ["Context"]),
        .library(name: "LLM", targets: ["LLM"]),
        .library(name: "Integrations", targets: ["Integrations"]),
        .library(name: "Persistence", targets: ["Persistence"]),
        .library(name: "UIComponents", targets: ["UIComponents"])
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "SnapSystem", dependencies: ["Core"]),
        .target(name: "SnapVision", dependencies: ["Core", "SnapSystem"], path: "Sources/SnapVision"),
        .target(name: "Context", dependencies: ["Core"]),
        .target(name: "LLM", dependencies: ["Core", "Context"]),
        .target(name: "Integrations", dependencies: ["Core", "LLM"]),
        .target(name: "Persistence", dependencies: ["Core"]),
        .target(name: "UIComponents", dependencies: ["Core"]),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(name: "SnapSystemTests", dependencies: ["SnapSystem"]),
        .testTarget(name: "PersistenceTests", dependencies: ["Persistence", "Core"]),
        .testTarget(name: "VisionTests", dependencies: ["SnapVision", "Core", "SnapSystem"]),
        .testTarget(name: "ContextTests", dependencies: ["Context"]),
        .testTarget(name: "LLMTests", dependencies: ["LLM", "Core"]),
        .testTarget(name: "IntegrationsTests", dependencies: ["Integrations"])
    ]
)
