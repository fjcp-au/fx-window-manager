import CoreGraphics
import Testing
import fx_window_manager_core

@Suite struct TweenTests {

    private let start = CGRect(x: 100, y: 200, width: 800, height: 600)
    private let end   = CGRect(x: 0,   y: 33,  width: 756, height: 879)

    @Test func endsAreExact() {
        #expect(Tween.frame(from: start, to: end, progress: 0) == start)
        #expect(Tween.frame(from: start, to: end, progress: 1) == end)
        #expect(Tween.frame(from: start, to: end, progress: 1.7) == end)
    }

    @Test func easesOut() {
        #expect(Tween.easeOut(0) == 0)
        #expect(Tween.easeOut(1) == 1)
        #expect(Tween.easeOut(0.5) == 0.875)
        #expect(Tween.easeOut(-1) == 0)
        #expect(Tween.easeOut(2) == 1)
    }

    /// Halfway through the time, seven-eighths of the way there, on whole points.
    @Test func halfway() {
        #expect(Tween.frame(from: start, to: end, progress: 0.5) == CGRect(x: 13, y: 54, width: 762, height: 844))
    }

    @Test func neverOvershoots() {
        for step in 0...20 {
            let frame = Tween.frame(from: start, to: end, progress: Double(step) / 20)
            #expect(frame.minX <= start.minX && frame.minX >= end.minX)
            #expect(frame.height >= start.height && frame.height <= end.height)
        }
    }
}
