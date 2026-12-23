import AppKit
import ApplicationServices

/// A window of another app, through the Accessibility API. Frames are in Accessibility coordinates (top-left origin).
struct AXWindow {

    let element: AXUIElement

    /// The window under a point (Accessibility coordinates): the element there, or the window it belongs to.
    static func at(_ point: CGPoint, systemWide: AXUIElement) -> AXWindow? {
        if let window = underPoint(point, systemWide: systemWide) {
            return window
        }
        // Some apps' title bars answer the hit test with an error or an element that has no window: ask the app instead.
        return fromWindowList(at: point)
    }

    private static func underPoint(_ point: CGPoint, systemWide: AXUIElement) -> AXWindow? {
        var hit: AXUIElement?
        let hitError = AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &hit)
        guard hitError == .success, let hit else {
            return nil
        }

        if string(hit, kAXRoleAttribute) == kAXWindowRole as String {
            return AXWindow(element: hit)
        }

        var window: CFTypeRef?
        let windowError = AXUIElementCopyAttributeValue(hit, kAXWindowAttribute as CFString, &window)
        guard windowError == .success, let window, CFGetTypeID(window) == AXUIElementGetTypeID() else {
            return nil
        }
        return AXWindow(element: window as! AXUIElement)
    }

    /// The topmost ordinary window at `point` by the window server's list, matched to the owning app's Accessibility
    /// window of the same frame.
    private static func fromWindowList(at point: CGPoint) -> AXWindow? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        for info in list {
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsInfo),
                  bounds.contains(point) else {
                continue
            }
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t else {
                return nil
            }

            var windows: CFTypeRef?
            let app = AXUIElementCreateApplication(pid)
            // A busy app can take a while to answer, so wait longer than for the hit test.
            AXUIElementSetMessagingTimeout(app, 3)
            guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &windows) == .success,
                  let elements = windows as? [AXUIElement] else {
                return nil
            }

            return elements.map(AXWindow.init).first { window in
                guard let frame = window.frame else {
                    return false
                }
                return abs(frame.minX - bounds.minX) < 2 && abs(frame.minY - bounds.minY) < 2
                    && abs(frame.width - bounds.width) < 2 && abs(frame.height - bounds.height) < 2
            }
        }
        return nil
    }

    /// Only ordinary windows snap: not dialogs, sheets, panels or palettes, and not a window in full screen.
    var isSnappable: Bool {
        Self.string(element, kAXRoleAttribute) == kAXWindowRole as String
            && Self.string(element, kAXSubroleAttribute) == kAXStandardWindowSubrole as String
            && !isFullScreen
    }

    private var isFullScreen: Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "AXFullScreen" as CFString, &value) == .success else {
            return false
        }
        return (value as? Bool) ?? false
    }

    var frame: CGRect? {
        var position = CGPoint.zero
        var size     = CGSize.zero
        guard let rawPosition = axValue(kAXPositionAttribute), AXValueGetValue(rawPosition, .cgPoint, &position),
              let rawSize     = axValue(kAXSizeAttribute),     AXValueGetValue(rawSize,     .cgSize,  &size) else {
            return nil
        }
        return CGRect(origin: position, size: size)
    }

    /// Position, then size, then position again: an app may refuse a size that doesn't fit where the window is
    /// still, or nudge the window back on screen when it grows.
    func setFrame(_ frame: CGRect) {
        setPosition(frame.origin)
        setSize(frame.size)
        setPosition(frame.origin)
    }

    /// One step of an animation: position and size once each. A frame the app won't take is put right at the end.
    func setFrameQuickly(_ frame: CGRect) {
        setPosition(frame.origin)
        setSize(frame.size)
    }

    var appName: String {
        var pid: pid_t = 0
        guard AXUIElementGetPid(element, &pid) == .success else {
            return "unknown app"
        }
        return NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)"
    }

    private func setPosition(_ point: CGPoint) {
        var point = point
        if let value = AXValueCreate(.cgPoint, &point) {
            AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, value)
        }
    }

    private func setSize(_ size: CGSize) {
        var size = size
        if let value = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, value)
        }
    }

    private func axValue(_ attribute: String) -> AXValue? {
        var raw: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &raw) == .success, let raw,
              CFGetTypeID(raw) == AXValueGetTypeID() else {
            return nil
        }
        return (raw as! AXValue)
    }

    private static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return value as? String
    }
}
