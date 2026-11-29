// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Konwerter",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Konwerter", targets: ["KonwerterApp"]),
        .executable(name: "ConverterCoreChecks", targets: ["ConverterCoreChecks"]),
        .library(name: "ConverterCore", targets: ["ConverterCore"]),
    ],
    targets: [
        .target(name: "ConverterCore"),
        .executableTarget(name: "KonwerterApp", dependencies: ["ConverterCore"]),
        .executableTarget(name: "ConverterCoreChecks", dependencies: ["ConverterCore"], path: "Tests/ConverterCoreTests"),
    ]
)
