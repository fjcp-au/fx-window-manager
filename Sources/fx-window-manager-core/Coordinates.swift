import CoreGraphics

/// The one place AppKit's coordinates and the Accessibility API's are converted.
///
/// - AppKit: origin at the bottom-left of the main screen (the one with the menu bar), y upwards.
/// - Accessibility (and Core Graphics' global display coordinates): origin at the top-left of the main screen, y downwards.
///
/// Both share the main screen's left edge and x direction, so only y changes. `mainScreenHeight` is
/// `NSScreen.screens[0].frame.maxY`; other screens can sit above or below it, so y can be negative in either system.
public enum Coordinates {

    public static func accessibilityPoint(fromAppKit point: CGPoint, mainScreenHeight: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: mainScreenHeight - point.y)
    }

    /// A rect's AppKit origin is its bottom-left corner, its Accessibility origin its top-left.
    public static func accessibilityRect(fromAppKit rect: CGRect, mainScreenHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: mainScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// The same formula as the other way round, since the flip is its own inverse.
    public static func appKitRect(fromAccessibility rect: CGRect, mainScreenHeight: CGFloat) -> CGRect {
        accessibilityRect(fromAppKit: rect, mainScreenHeight: mainScreenHeight)
    }
}


public enum Screens {

    /// The index of the screen frame (AppKit coordinates) holding the cursor, by `NSMouseInRect`'s rule:
    /// x in [minX, maxX), y in (minY, maxY].
    public static func index(containing point: CGPoint, in frames: [CGRect]) -> Int? {
        frames.firstIndex { frame in
            point.x >= frame.minX && point.x < frame.maxX && point.y > frame.minY && point.y <= frame.maxY
        }
    }
}


extension CGRect {

    /// `x,y wxh` in whole points, for the log.
    public var logDescription: String {
        "\(Int(minX.rounded())),\(Int(minY.rounded())) \(Int(width.rounded()))x\(Int(height.rounded()))"
    }
}
