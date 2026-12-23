import AppKit
import ApplicationServices
import fx_window_manager_core

/// Watches the mouse and snaps a window dragged by its title bar to where it is let go, showing the centre marker
/// while it is dragged and where it will go while it is held in a zone, then easing it into place.
///
/// The monitor only listens: it never sees or changes the events of the app being dragged in, so a drag behaves
/// exactly as it would without this app, and the snap happens after it.
@MainActor
final class Snapper {

    /// The window under the mouse when the button went down, and what is known of the drag so far.
    private struct Drag {
        enum State {
            case undecided  // not seen to move yet
            case dragged    // seen to move without resizing: dragged by its title bar
            case ignored    // resized, or not a window that snaps
        }

        let window: AXWindow
        let start:  CGRect   // Accessibility coordinates
        var state = State.undecided
        var lastLook: TimeInterval = 0
    }

    /// How often to look at the window, while it isn't yet known to be dragged.
    private static let lookInterval = 0.05

    private let log: Log
    private let preview    = Preview()
    private let marker     = Marker()
    private let systemWide = AXUIElementCreateSystemWide()
    private var monitor: Any?
    private var drag: Drag?
    private var animation: WindowAnimation?

    init(log: Log) {
        self.log = log
        // A hung app mustn't hang this one for the default six seconds.
        AXUIElementSetMessagingTimeout(systemWide, 0.5)
    }

    func start() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp, .flagsChanged]) { [weak self] event in
            // Global monitors are called on the main thread.
            MainActor.assumeIsolated {
                switch event.type {
                case .leftMouseDown:                  self?.mouseDown()
                case .leftMouseDragged, .flagsChanged: self?.dragged(modifiers: event.modifierFlags)
                case .leftMouseUp:                    self?.mouseUp(modifiers: event.modifierFlags)
                default:                              break
                }
            }
        }
        log.write("watching for window drags")
    }

    private func mouseDown() {
        // A window still easing into place gets there now, before anything else moves.
        animation?.finish()
        animation = nil

        drag = nil
        hideOutlines()

        let point = Coordinates.accessibilityPoint(fromAppKit: NSEvent.mouseLocation, mainScreenHeight: mainScreenHeight)
        guard let window = AXWindow.at(point, systemWide: systemWide), let frame = window.frame else {
            return
        }
        drag = Drag(window: window, start: frame)
    }

    /// The cursor moved, or a modifier key changed, with the button down: show or hide the marker and the outline.
    ///
    /// Until the window is seen to move it is looked at every 50 ms at most; after that only as the cursor enters a
    /// zone, for where the outline grows from.
    private func dragged(modifiers: NSEvent.ModifierFlags) {
        guard drag != nil, !modifiers.contains(.command), isDragged(), let screen = screenUnderMouse() else {
            hideOutlines()
            return
        }

        guard let area = Grid.area(at: NSEvent.mouseLocation, frame: screen.frame, visibleFrame: screen.usableFrame) else {
            marker.show(Grid.zoneFrames(frame: screen.frame, visibleFrame: screen.usableFrame))
            preview.hide()
            return
        }
        // The zones show until the cursor is in one; then only the outline of where the window goes.
        marker.hide()
        let target = Grid.targetFrame(for: area, visibleFrame: screen.usableFrame)

        if preview.isShown {
            preview.move(to: target)
        } else if let zone = Grid.zoneFrame(for: area, frame: screen.frame, visibleFrame: screen.usableFrame) {
            // Grows out of the square the cursor is in, not out of the window.
            preview.show(target, from: zone)
        }
    }

    /// Whether the window is being dragged by its title bar, looking at it if that isn't known yet.
    private func isDragged() -> Bool {
        switch drag!.state {
        case .dragged: return true
        case .ignored: return false
        case .undecided: break
        }

        let now = ProcessInfo.processInfo.systemUptime
        guard now - drag!.lastLook >= Self.lookInterval else {
            return false
        }
        drag!.lastLook = now

        guard let frame = drag!.window.frame else {
            return false
        }
        if frame.size != drag!.start.size {
            drag!.state = .ignored
        } else if frame.origin != drag!.start.origin {
            drag!.state = drag!.window.isSnappable ? .dragged : .ignored
        }
        return drag!.state == .dragged
    }

    private func mouseUp(modifiers: NSEvent.ModifierFlags) {
        hideOutlines()

        guard let drag else {
            return
        }
        self.drag = nil

        // Moved but not resized: dragged by its title bar. A click, or a drag of an edge or corner, isn't.
        let window = drag.window
        let before = drag.start
        guard let after = window.frame, after.origin != before.origin, after.size == before.size else {
            return
        }

        guard let screen = screenUnderMouse(),
              let area = Grid.area(at: NSEvent.mouseLocation, frame: screen.frame, visibleFrame: screen.usableFrame),
              window.isSnappable else {
            return
        }

        if modifiers.contains(.command) {
            log.write("\(window.appName): not snapped, Command held")
            return
        }

        let screenFrame = screen.frame
        let usableFrame = screen.usableFrame
        let target = Coordinates.accessibilityRect(fromAppKit: Grid.targetFrame(for: area, visibleFrame: usableFrame), mainScreenHeight: mainScreenHeight)

        // Let the app finish its own end of the drag first, or it may put the window back where it let go.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, log] in
            self?.animation = WindowAnimation(window: window, from: after, to: target) {
                let result = window.frame
                var line   = "\(window.appName): \(area.rawValue), \(after.logDescription) -> \(target.logDescription) (screen \(screenFrame.logDescription), usable \(usableFrame.logDescription))"
                if let result, result != target {
                    line += ", but it is \(result.logDescription)"
                } else if result == nil {
                    line += ", but its frame can't be read back"
                }
                log.write(line)
            }
        }
    }

    private func hideOutlines() {
        preview.hide()
        marker.hide()
    }

    private func screenUnderMouse() -> NSScreen? {
        // (see `NSScreen.usableFrame` below)
        let screens = NSScreen.screens
        guard let index = Screens.index(containing: NSEvent.mouseLocation, in: screens.map(\.frame)) else {
            return nil
        }
        return screens[index]
    }

    private var mainScreenHeight: CGFloat {
        NSScreen.screens.first?.frame.maxY ?? 0
    }
}
