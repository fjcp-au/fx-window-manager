import AppKit
import QuartzCore

/// The outline of where a dragged window will go, shown while the cursor is in a zone.
///
/// It grows out of the dragged window to the target, slides between targets as the cursor moves from zone to zone,
/// and fades away.
@MainActor
final class Preview {

    private let window: NSWindow
    private var target: CGRect?

    private static let growDuration = 0.2
    private static let fadeDuration = 0.15

    init() {
        window = makeOutlineWindow()
    }

    var isShown: Bool {
        target != nil
    }

    /// Shows the outline at `frame`, both in AppKit coordinates. Shown for the first time, or again after fading,
    /// it grows from `start`, the dragged window's frame.
    func show(_ frame: CGRect, from start: CGRect) {
        guard frame != target else {
            return
        }

        if target == nil {
            window.setFrame(start, display: false)
            window.alphaValue = 0
            window.orderFrontRegardless()
        }
        target = frame

        NSAnimationContext.runAnimationGroup { context in
            context.duration       = Self.growDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(frame, display: true)
            window.animator().alphaValue = 1
        }
    }

    /// Moves the outline to another target, from wherever it is now.
    func move(to frame: CGRect) {
        show(frame, from: window.frame)
    }

    func hide() {
        guard target != nil else {
            return
        }
        target = nil
        fadeOut(window, duration: Self.fadeDuration) { [weak self] in
            self?.target == nil
        }
    }
}


/// The zones' markers: an outline for each zone (the menu bar, the strips and the centre), shown while a window is
/// dragged.
@MainActor
final class Marker {

    private var windows: [NSWindow] = []
    private var frames: [CGRect]?

    private static let fadeDuration = 0.15

    /// Fades the markers in at `frames` (AppKit coordinates), or moves them there, to another screen, if they are up.
    func show(_ frames: [CGRect]) {
        guard frames != self.frames else {
            return
        }
        let wasHidden = self.frames == nil
        self.frames = frames

        while windows.count < frames.count {
            windows.append(makeOutlineWindow())
        }
        for (window, frame) in zip(windows, frames) {
            window.setFrame(frame, display: true)

            if wasHidden {
                window.alphaValue = 0
                window.orderFrontRegardless()
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = Self.fadeDuration
                    window.animator().alphaValue = 1
                }
            }
        }
    }

    func hide() {
        guard frames != nil else {
            return
        }
        frames = nil
        for window in windows {
            fadeOut(window, duration: Self.fadeDuration) { [weak self] in
                self?.frames == nil
            }
        }
    }
}


/// A borderless window that clicks pass through, above ordinary windows and the menu bar, and on every Space, holding an outline.
@MainActor
private func makeOutlineWindow() -> NSWindow {
    let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
    window.isOpaque             = false
    window.backgroundColor      = .clear
    window.hasShadow            = false
    window.ignoresMouseEvents   = true
    window.isReleasedWhenClosed = false
    window.animationBehavior    = .none
    window.level                = .init(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)   // over the menu bar, for its zone
    window.collectionBehavior   = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    window.contentView          = OutlineView()
    return window
}

/// Fades a window out, then takes it off screen, unless `stillHidden` says it was shown again while it faded.
@MainActor
private func fadeOut(_ window: NSWindow, duration: Double, stillHidden: @escaping @MainActor () -> Bool) {
    NSAnimationContext.runAnimationGroup({ context in
        context.duration = duration
        window.animator().alphaValue = 0
    }, completionHandler: {
        MainActor.assumeIsolated {
            if stillHidden() {
                window.orderOut(nil)
            }
        }
    })
}


/// A rounded frame with a faint fill: a white line inside a thin dark one, so it shows on light and dark windows alike.
private final class OutlineView: NSView {

    private static let radius: CGFloat = 12

    private let inner = NSView()

    override init(frame: NSRect) {
        super.init(frame: frame)

        wantsLayer = true
        layer?.cornerRadius    = Self.radius
        layer?.borderWidth     = 1
        layer?.borderColor     = NSColor(white: 0, alpha: 0.35).cgColor
        layer?.backgroundColor = NSColor(white: 1, alpha: 0.15).cgColor

        inner.wantsLayer = true
        inner.layer?.cornerRadius = Self.radius - 1
        inner.layer?.borderWidth  = 3
        inner.layer?.borderColor  = NSColor(white: 1, alpha: 0.9).cgColor
        addSubview(inner)
    }

    // Laid out by hand: the window starts at zero size, where autoresizing would lose the inset.
    override func resizeSubviews(withOldSize oldSize: NSSize) {
        guard bounds.width > 2, bounds.height > 2 else {
            return
        }
        inner.frame = bounds.insetBy(dx: 1, dy: 1)
    }

    required init?(coder: NSCoder) {
        fatalError("not used from a nib")
    }
}
