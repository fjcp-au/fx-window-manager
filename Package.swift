// swift-tools-version: 6.0

import PackageDescription

// Everything that can be worked out without a screen is in the library, with
// unit tests; the app and the icon writer are thin around it.
//
// SwiftPM can't make a `.app`, so `fx-build` assembles the bundle around the
// app's binary.
let package = Package(
    name: "fx-window-manager",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "fx-window-manager-core"),
        .executableTarget(name: "fx-window-manager",      dependencies: ["fx-window-manager-core"]),
        .executableTarget(name: "fx-window-manager-icon", dependencies: ["fx-window-manager-core"]),
        .testTarget(name: "fx-window-manager-core-tests", dependencies: ["fx-window-manager-core"]),
    ],
    // Swift 5 language mode: the Accessibility API's
    // C globals (kAXTrustedCheckOptionPrompt and friends) are errors under
    // Swift 6's concurrency checking, though everything here runs on the main
    // thread.
    swiftLanguageModes: [.v5]
)
