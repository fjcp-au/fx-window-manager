import Foundation
import fx_window_manager_core

/// Moves another app's window to a frame over a fifth of a second, easing out, as the outline does.
///
/// The Accessibility API can only set a window's frame, not animate it, so this sets it about sixty times a second.
/// Progress follows the clock, not the steps: an app slow to resize skips frames but still lands on time.
/// The last step sets the target exactly, the careful way `setFrame` does.
@MainActor
final class WindowAnimation {

    static let duration = 0.2

    private let window: AXWindow
    private let start:  CGRect
    private let target: CGRect
    private let began = ProcessInfo.processInfo.systemUptime
    private let done: () -> Void
    private var timer: Timer?

    /// Starts moving `window` from `start` to `target` (Accessibility coordinates); `done` runs once it is there.
    init(window: AXWindow, from start: CGRect, to target: CGRect, done: @escaping () -> Void) {
        self.window = window
        self.start  = start
        self.target = target
        self.done   = done

        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.step()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        step()
    }

    var isRunning: Bool {
        timer != nil
    }

    /// Puts the window where it is going now, as another drag begins.
    func finish() {
        guard isRunning else {
            return
        }
        stop()
    }

    private func step() {
        guard isRunning else {
            return
        }
        let progress = (ProcessInfo.processInfo.systemUptime - began) / Self.duration
        if progress >= 1 {
            stop()
            return
        }
        window.setFrameQuickly(Tween.frame(from: start, to: target, progress: progress))
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        window.setFrame(target)
        done()
    }
}
