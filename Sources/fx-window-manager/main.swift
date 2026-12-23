import AppKit

// A normal app: a Dock icon and a menu, no windows of its own.
// Top-level code runs on the main thread, but Swift doesn't treat it as main-actor isolated.
MainActor.assumeIsolated {
    let app      = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    app.run()
}
