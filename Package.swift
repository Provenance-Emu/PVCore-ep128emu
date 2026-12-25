// swift-tools-version:6.0
import PackageDescription
import Foundation

// Only Provenance's explicit submodule layout uses the app's gitlink.
// A standalone checkout always resolves the reviewed remote revision.
let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let appRoot = packageRoot.deletingLastPathComponent().deletingLastPathComponent()
let isAppWrapper = packageRoot.path.hasSuffix("/Cores/ep128emu")
    && FileManager.default.fileExists(atPath: appRoot.appendingPathComponent("Provenance.xcodeproj/project.pbxproj").path)
let bridge: Package.Dependency = isAppWrapper
    ? .package(path: "../../PVCoreBridgeRetro")
    : .package(url: "https://github.com/Provenance-Emu/PVCoreBridgeRetro.git", revision: "ea5f8d987e66b4c9069403cd9e207f4a172fd032")

let package = Package(
    name: "PVEP128Emu",
    platforms: [.iOS(.v17), .tvOS(.v17), .macOS(.v14), .macCatalyst(.v17)],
    products: [
        .library(name: "PVEP128Emu", targets: ["PVEP128Emu"]),
        .library(name: "PVEP128Emu-Dynamic", type: .dynamic, targets: ["PVEP128Emu"])
    ],
    dependencies: [
        bridge,
        .package(url: "https://github.com/Provenance-Emu/PVCoreSDK.git", revision: "9248e05e2560f88a521ad55a3f672a73ca655459"),
        .package(url: "https://github.com/Provenance-Emu/PVLogging.git", .upToNextMinor(from: "1.0.1")),
        .package(url: "https://github.com/Provenance-Emu/PVPlists.git", exact: "1.0.0")
    ],
    targets: [
        .target(
            name: "PVEP128Emu",
            dependencies: [
                "PVEP128EmuBridge",
                .product(name: "PVCoreBridge", package: "PVCoreSDK"),
                .product(name: "PVCoreObjCBridge", package: "PVCoreSDK"),
                .product(name: "PVEmulatorCore", package: "PVCoreSDK"), "PVLogging", "PVPlists",
                .product(name: "PVCoreBridgeRetro", package: "PVCoreBridgeRetro")
            ],
            path: "PVEP128EmuCore",
            exclude: ["PVEP128EmuCore.mm", "PVEP128EmuCore.h"],
            resources: [.copy("Resources/Core.plist")]
        ),
        .target(
            name: "PVEP128EmuBridge",
            dependencies: [
                "libep128emu", .product(name: "PVCoreBridge", package: "PVCoreSDK"), .product(name: "PVCoreObjCBridge", package: "PVCoreSDK"),
                .product(name: "PVCoreBridgeRetro", package: "PVCoreBridgeRetro")
            ],
            path: "Sources/PVEP128EmuBridge",
            sources: ["PVEP128EmuCore.mm"],
            publicHeadersPath: "include",
            cxxSettings: [.unsafeFlags(["-fmodules", "-fcxx-modules"])],
            linkerSettings: [
                .linkedLibrary("c++"),
                .linkedLibrary("z"),
                // The legacy bridge uses dlsym on this framework: retain all retro_* exports.
                .unsafeFlags(["-Xlinker", "-all_load"])
            ]
        ),
        .binaryTarget(
            name: "libep128emu",
            url: "https://github.com/Provenance-Emu/Core-ep128emu/releases/download/apple-1.2.13-7746bbc-r4/libep128emu.xcframework.zip",
            checksum: "810b8fb88841e6c091e0944827ac89a35ef99e341523c59def91bc9061ac4e09"
        )
    ],
    swiftLanguageModes: [.v5],
    cxxLanguageStandard: .gnucxx17
)
