import AppKit


extension NSScreen {
    /// The visible frame, but with an auto-hiding Dock's space given back: macOS keeps reserving it on some setups.
    var usableFrame: CGRect {
        guard UserDefaults(suiteName: "com.apple.dock")?.bool(forKey: "autohide") == true else {
            return visibleFrame
        }
        // Keep the menu bar's inset at the top; the Dock gives nothing at any other edge.
        return CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: visibleFrame.maxY - frame.minY)
    }
}
