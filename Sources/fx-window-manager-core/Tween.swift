import CoreGraphics

/// The frames a window passes through as it eases into place: quick at first, slowing to a stop.
public enum Tween {

    /// How far along an ease-out is at `progress` (0 to 1, clamped): a cubic, so it starts fast and settles gently.
    public static func easeOut(_ progress: Double) -> Double {
        let t = min(max(progress, 0), 1)
        return 1 - pow(1 - t, 3)
    }

    /// The frame `progress` of the way from `start` to `end`, eased out and on whole points; exactly `end` at 1.
    public static func frame(from start: CGRect, to end: CGRect, progress: Double) -> CGRect {
        if progress >= 1 {
            return end
        }
        let eased = CGFloat(easeOut(progress))

        func step(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
            (a + (b - a) * eased).rounded()
        }
        return CGRect(x: step(start.minX, end.minX), y: step(start.minY, end.minY),
                      width: step(start.width, end.width), height: step(start.height, end.height))
    }
}
