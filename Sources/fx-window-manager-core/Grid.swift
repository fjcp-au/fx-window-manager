import CoreGraphics

/// Where a window goes when it is let go of: the menu bar's full screen, a half or quarter from the squares at the
/// screen's corners and edges, or the middle of the screen from the square at its centre.
public enum SnapArea: String, CaseIterable, Sendable {
    case fullScreen  = "full screen"
    case centre      = "centre"
    case topLeft     = "top left quarter"
    case top         = "top half"
    case topRight    = "top right quarter"
    case left        = "left half"
    case right       = "right half"
    case bottomLeft  = "bottom left quarter"
    case bottom      = "bottom half"
    case bottomRight = "bottom right quarter"
}


/// The snapping grid, in AppKit's coordinates: from the bottom-left of the main screen, upwards.
public enum Grid {

    /// The menu bar's height when it is hidden; the squares are sized from it.
    public static let hiddenMenuBarBand: CGFloat = 24

    /// The area the cursor is in, or nil when it is in none of the zones.
    ///
    /// The zones are the menu bar, for full screen, and under it nine squares, each two menu bars wide and tall: one at
    /// each corner of the screen (a quarter), one in the middle of each edge (a half), and one at the centre.
    ///
    /// AppKit puts the cursor in a screen the way `NSMouseInRect` does: x in [minX, maxX), y in (minY, maxY].
    /// So the top row of pixels, the one the cursor stops at, has y == frame.maxY. The bottom row, y == frame.minY,
    /// counts too, so the squares reach the very edge.
    public static func area(at point: CGPoint, frame: CGRect, visibleFrame: CGRect) -> SnapArea? {
        for (area, zone) in zones(frame: frame, visibleFrame: visibleFrame) {
            let belowTop = area == .fullScreen ? point.y > zone.minY : point.y > zone.minY || (zone.minY == frame.minY && point.y == zone.minY)
            if point.x >= zone.minX && point.x < zone.maxX && belowTop && point.y <= zone.maxY {
                return area
            }
        }
        return nil
    }

    /// The centre zone: a square at the middle of the visible frame, as wide and tall as two menu bars. It is in the
    /// middle of where a window snapped to it goes.
    public static func centreMarker(frame: CGRect, visibleFrame v: CGRect) -> CGRect {
        let band = band(frame: frame, visibleFrame: v)
        return CGRect(x: (v.midX - band).rounded(.down), y: (v.midY - band).rounded(.down), width: band * 2, height: band * 2)
    }

    /// Every zone to outline while a window is dragged, in the order: the menu bar, the centre, then the squares
    /// clockwise from the top left. Each one is the zone `area(at:)` finds.
    public static func zoneFrames(frame: CGRect, visibleFrame: CGRect) -> [CGRect] {
        zones(frame: frame, visibleFrame: visibleFrame).map(\.1)
    }

    /// The zone that gives `area`: what the preview grows out of.
    public static func zoneFrame(for area: SnapArea, frame: CGRect, visibleFrame: CGRect) -> CGRect? {
        zones(frame: frame, visibleFrame: visibleFrame).first { $0.0 == area }?.1
    }

    /// The zones with their areas. The edge squares line up with the centre one, so the nine make a cross and corners.
    private static func zones(frame: CGRect, visibleFrame: CGRect) -> [(SnapArea, CGRect)] {
        let band          = band(frame: frame, visibleFrame: visibleFrame)
        let side          = band * 2
        let menuBarBottom = frame.maxY - band
        let centre        = centreMarker(frame: frame, visibleFrame: visibleFrame)

        let left   = frame.minX
        let right  = frame.maxX - side
        let bottom = frame.minY
        let top    = menuBarBottom - side

        func square(_ x: CGFloat, _ y: CGFloat) -> CGRect { CGRect(x: x, y: y, width: side, height: side) }

        return [
            (.fullScreen,  CGRect(x: frame.minX, y: menuBarBottom, width: frame.width, height: band)),
            (.centre,      centre),
            (.topLeft,     square(left,  top)),
            (.top,         square(centre.minX, top)),
            (.topRight,    square(right, top)),
            (.right,       square(right, centre.minY)),
            (.bottomRight, square(right, bottom)),
            (.bottom,      square(centre.minX, bottom)),
            (.bottomLeft,  square(left,  bottom)),
            (.left,        square(left,  centre.minY)),
        ]
    }

    /// The frame a window snapped to `area` gets, within the screen's visible frame (without the menu bar and Dock).
    ///
    /// An odd width or height gives the extra point to the right or top part, so the parts always tile the whole.
    /// The centre is half the width and half the height, in the middle, on whole points.
    public static func targetFrame(for area: SnapArea, visibleFrame v: CGRect) -> CGRect {
        if area == .centre {
            let width  = (v.width / 2).rounded(.down)
            let height = (v.height / 2).rounded(.down)
            return CGRect(x: v.minX + ((v.width - width) / 2).rounded(.down), y: v.minY + ((v.height - height) / 2).rounded(.down),
                          width: width, height: height)
        }

        let leftWidth    = (v.width / 2).rounded(.down)
        let rightWidth   = v.width - leftWidth
        let bottomHeight = (v.height / 2).rounded(.down)
        let topHeight    = v.height - bottomHeight

        let left   = (x: v.minX,             width: leftWidth)
        let right  = (x: v.minX + leftWidth, width: rightWidth)
        let whole  = (x: v.minX,             width: v.width)
        let bottom = (y: v.minY,                height: bottomHeight)
        let top    = (y: v.minY + bottomHeight, height: topHeight)
        let full   = (y: v.minY,                height: v.height)

        let (column, row) = switch area {
        case .fullScreen, .centre: (whole, full)   // the centre is done above
        case .topLeft:     (left,  top)
        case .top:         (whole, top)
        case .topRight:    (right, top)
        case .left:        (left,  full)
        case .right:       (right, full)
        case .bottomLeft:  (left,  bottom)
        case .bottom:      (whole, bottom)
        case .bottomRight: (right, bottom)
        }

        return CGRect(x: column.x, y: row.y, width: column.width, height: row.height)
    }

    /// The menu bar's height. The Dock is never at the top, so whatever is above the visible frame is the menu bar.
    /// With the menu bar hidden there is nothing above it, and the usual height stands in.
    private static func band(frame: CGRect, visibleFrame: CGRect) -> CGFloat {
        let menuBar = frame.maxY - visibleFrame.maxY
        return menuBar > 0 ? menuBar : hiddenMenuBarBand
    }
}
