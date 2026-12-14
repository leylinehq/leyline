// swift-tools-version:6.0
// SPDX-License-Identifier: GPL-3.0-or-later
import PackageDescription

let package = Package(
    name: "Leyline",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "Leyline", path: "Sources/Leyline")
    ],
    swiftLanguageModes: [.v5]
)
