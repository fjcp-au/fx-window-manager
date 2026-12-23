import CoreGraphics
import Testing
import fx_window_manager_core

/// A 1512×982 laptop screen: a 33-point menu bar, the Dock at the bottom taking 70 points.
/// So the squares are 66 points: x < 66, x ≥ 1446, y ≤ 66, and 883 < y ≤ 949 under the menu bar.
private let frame   = CGRect(x: 0, y: 0, width: 1512, height: 982)
private let visible = CGRect(x: 0, y: 70, width: 1512, height: 879)   // top at 949, under the menu bar

@Suite struct GridAreaTests {

    @Test func menuBarIsFullScreen() {
        #expect(Grid.area(at: CGPoint(x: 10,   y: 982), frame: frame, visibleFrame: visible) == .fullScreen)
        #expect(Grid.area(at: CGPoint(x: 756,  y: 960), frame: frame, visibleFrame: visible) == .fullScreen)
        #expect(Grid.area(at: CGPoint(x: 1511, y: 950), frame: frame, visibleFrame: visible) == .fullScreen)
    }

    /// The corner squares are quarters; the squares in the middle of the edges are halves. The middle ones line up
    /// with the centre square (x in [723, 789), y in (476, 542]).
    @Test(arguments: [
        (CGPoint(x: 10,   y: 940), SnapArea.topLeft),
        (CGPoint(x: 756,  y: 930), SnapArea.top),
        (CGPoint(x: 1500, y: 940), SnapArea.topRight),
        (CGPoint(x: 1500, y: 500), SnapArea.right),
        (CGPoint(x: 1500, y: 20),  SnapArea.bottomRight),
        (CGPoint(x: 756,  y: 20),  SnapArea.bottom),
        (CGPoint(x: 10,   y: 20),  SnapArea.bottomLeft),
        (CGPoint(x: 10,   y: 500), SnapArea.left),
        (CGPoint(x: 756,  y: 509), SnapArea.centre),
    ])
    func eachSquare(point: CGPoint, area: SnapArea) {
        #expect(Grid.area(at: point, frame: frame, visibleFrame: visible) == area)
    }

    @Test(arguments: [CGPoint(x: 0, y: 949), CGPoint(x: 1511, y: 949), CGPoint(x: 0, y: 0), CGPoint(x: 1511, y: 0)])
    func theVeryCornersCount(point: CGPoint) {
        let area = Grid.area(at: point, frame: frame, visibleFrame: visible)
        #expect([SnapArea.topLeft, .topRight, .bottomLeft, .bottomRight].contains(area))
    }

    /// Away from the squares nothing snaps: along the edges between them, and everywhere inside.
    @Test(arguments: [CGPoint(x: 400, y: 930), CGPoint(x: 1100, y: 20), CGPoint(x: 10, y: 300), CGPoint(x: 1500, y: 700), CGPoint(x: 400, y: 475), CGPoint(x: 756, y: 700), CGPoint(x: 100, y: 900)])
    func betweenTheSquaresDoesNothing(point: CGPoint) {
        #expect(Grid.area(at: point, frame: frame, visibleFrame: visible) == nil)
    }

    @Test func squareEdges() {
        #expect(Grid.area(at: CGPoint(x: 65.9,   y: 940), frame: frame, visibleFrame: visible) == .topLeft)
        #expect(Grid.area(at: CGPoint(x: 66,     y: 940), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 1445.9, y: 940), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 1446,   y: 940), frame: frame, visibleFrame: visible) == .topRight)
        #expect(Grid.area(at: CGPoint(x: 10,     y: 66),  frame: frame, visibleFrame: visible) == .bottomLeft)
        #expect(Grid.area(at: CGPoint(x: 10,     y: 66.1), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 10,     y: 883), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 10,     y: 883.1), frame: frame, visibleFrame: visible) == .topLeft)
    }

    /// The marker is 66 points square, at the middle of the visible frame (756, 509.5) on whole points:
    /// x in [723, 789), y in (476, 542].
    @Test func centreMarker() {
        #expect(Grid.centreMarker(frame: frame, visibleFrame: visible) == CGRect(x: 723, y: 476, width: 66, height: 66))

        #expect(Grid.area(at: CGPoint(x: 756, y: 509), frame: frame, visibleFrame: visible) == .centre)
        #expect(Grid.area(at: CGPoint(x: 723, y: 477), frame: frame, visibleFrame: visible) == .centre)
        #expect(Grid.area(at: CGPoint(x: 788.9, y: 542), frame: frame, visibleFrame: visible) == .centre)
        #expect(Grid.area(at: CGPoint(x: 722.9, y: 509), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 789, y: 509), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 756, y: 476), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 756, y: 542.1), frame: frame, visibleFrame: visible) == nil)
    }

    /// The outlined zones: the menu bar, the centre, then the squares clockwise from the top left; none overlapping.
    @Test func zoneFrames() {
        let zones = Grid.zoneFrames(frame: frame, visibleFrame: visible)

        #expect(zones.count == 10)
        #expect(zones[0] == CGRect(x: 0, y: 949, width: 1512, height: 33))     // menu bar
        #expect(zones[1] == CGRect(x: 723, y: 476, width: 66, height: 66))    // centre
        #expect(zones[2] == CGRect(x: 0, y: 883, width: 66, height: 66))      // top left
        #expect(zones[3] == CGRect(x: 723, y: 883, width: 66, height: 66))    // top
        #expect(zones[4] == CGRect(x: 1446, y: 883, width: 66, height: 66))   // top right
        #expect(zones[5] == CGRect(x: 1446, y: 476, width: 66, height: 66))   // right
        #expect(zones[6] == CGRect(x: 1446, y: 0, width: 66, height: 66))     // bottom right
        #expect(zones[7] == CGRect(x: 723, y: 0, width: 66, height: 66))      // bottom
        #expect(zones[8] == CGRect(x: 0, y: 0, width: 66, height: 66))        // bottom left
        #expect(zones[9] == CGRect(x: 0, y: 476, width: 66, height: 66))      // left

        for (index, zone) in zones.enumerated() {
            for other in zones[(index + 1)...] {
                #expect(zone.intersection(other).isEmpty || zone.intersection(other).width * zone.intersection(other).height < 0.001)
            }
        }
    }

    /// With the Dock on the left the marker follows the visible frame's middle, not the screen's.
    @Test func centreMarkerFollowsTheVisibleFrame() {
        let visible = CGRect(x: 64, y: 0, width: 1448, height: 949)
        #expect(Grid.centreMarker(frame: frame, visibleFrame: visible) == CGRect(x: 755, y: 441, width: 66, height: 66))
    }

    /// With the menu bar hidden the visible frame reaches the top; 24-point bars stand in for it.
    @Test func hiddenMenuBar() {
        let visible = CGRect(x: 0, y: 70, width: 1512, height: 912)
        #expect(Grid.area(at: CGPoint(x: 756, y: 959), frame: frame, visibleFrame: visible) == .fullScreen)
        #expect(Grid.area(at: CGPoint(x: 756, y: 958), frame: frame, visibleFrame: visible) == .top)
        #expect(Grid.area(at: CGPoint(x: 756, y: 910), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 47,  y: 520), frame: frame, visibleFrame: visible) == .left)
        #expect(Grid.area(at: CGPoint(x: 48,  y: 520), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.centreMarker(frame: frame, visibleFrame: visible) == CGRect(x: 732, y: 502, width: 48, height: 48))
    }

    /// A second screen to the right of the main one and lower, with a 25-point menu bar: the zones follow its frame.
    @Test func screenAwayFromTheOrigin() {
        let frame   = CGRect(x: 1512, y: -300, width: 2560, height: 1440)
        let visible = CGRect(x: 1512, y: -300, width: 2560, height: 1415)

        #expect(Grid.area(at: CGPoint(x: 1600, y: 1130), frame: frame, visibleFrame: visible) == .fullScreen)
        #expect(Grid.area(at: CGPoint(x: 1520, y: 1100), frame: frame, visibleFrame: visible) == .topLeft)
        #expect(Grid.area(at: CGPoint(x: 4060, y: -290), frame: frame, visibleFrame: visible) == .bottomRight)
        #expect(Grid.area(at: CGPoint(x: 1600, y: 1000), frame: frame, visibleFrame: visible) == nil)
        #expect(Grid.area(at: CGPoint(x: 2792, y: 400),  frame: frame, visibleFrame: visible) == .centre)
        #expect(Grid.area(at: CGPoint(x: 2792, y: 300),  frame: frame, visibleFrame: visible) == nil)
    }
}


@Suite struct GridTargetTests {

    @Test func dockAtTheBottom() {
        #expect(Grid.targetFrame(for: .fullScreen,  visibleFrame: visible) == visible)
        #expect(Grid.targetFrame(for: .left,        visibleFrame: visible) == CGRect(x: 0,   y: 70,  width: 756,  height: 879))
        #expect(Grid.targetFrame(for: .right,       visibleFrame: visible) == CGRect(x: 756, y: 70,  width: 756,  height: 879))
        #expect(Grid.targetFrame(for: .top,         visibleFrame: visible) == CGRect(x: 0,   y: 509, width: 1512, height: 440))
        #expect(Grid.targetFrame(for: .bottom,      visibleFrame: visible) == CGRect(x: 0,   y: 70,  width: 1512, height: 439))
        #expect(Grid.targetFrame(for: .topLeft,     visibleFrame: visible) == CGRect(x: 0,   y: 509, width: 756,  height: 440))
        #expect(Grid.targetFrame(for: .topRight,    visibleFrame: visible) == CGRect(x: 756, y: 509, width: 756,  height: 440))
        #expect(Grid.targetFrame(for: .bottomLeft,  visibleFrame: visible) == CGRect(x: 0,   y: 70,  width: 756,  height: 439))
        #expect(Grid.targetFrame(for: .bottomRight, visibleFrame: visible) == CGRect(x: 756, y: 70,  width: 756,  height: 439))
        #expect(Grid.targetFrame(for: .centre,      visibleFrame: visible) == CGRect(x: 378, y: 290, width: 756,  height: 439))
    }

    /// Odd sizes: the half is rounded down, and so is the margin on the left and below.
    @Test func centreOnOddSizes() {
        let visible = CGRect(x: 1512, y: -300, width: 2561, height: 1415)
        #expect(Grid.targetFrame(for: .centre, visibleFrame: visible) == CGRect(x: 2152, y: 54, width: 1280, height: 707))
    }

    @Test func dockOnTheLeft() {
        let visible = CGRect(x: 64, y: 0, width: 1448, height: 949)

        #expect(Grid.targetFrame(for: .left,    visibleFrame: visible) == CGRect(x: 64,  y: 0,   width: 724, height: 949))
        #expect(Grid.targetFrame(for: .right,   visibleFrame: visible) == CGRect(x: 788, y: 0,   width: 724, height: 949))
        #expect(Grid.targetFrame(for: .topLeft, visibleFrame: visible) == CGRect(x: 64,  y: 474, width: 724, height: 475))
    }

    /// The extra point of an odd width or height goes to the right or top part, so the parts tile the whole.
    @Test(arguments: SnapArea.allCases)
    func partsStayInside(area: SnapArea) {
        let visible = CGRect(x: 1512, y: -300, width: 2561, height: 1415)
        let target  = Grid.targetFrame(for: area, visibleFrame: visible)

        #expect(visible.contains(target))
        #expect(target.minX == target.minX.rounded() && target.width == target.width.rounded())
        #expect(target.minY == target.minY.rounded() && target.height == target.height.rounded())
    }

    @Test func oddSizesTile() {
        let visible = CGRect(x: 1512, y: -300, width: 2561, height: 1415)
        let left    = Grid.targetFrame(for: .left,   visibleFrame: visible)
        let right   = Grid.targetFrame(for: .right,  visibleFrame: visible)
        let top     = Grid.targetFrame(for: .top,    visibleFrame: visible)
        let bottom  = Grid.targetFrame(for: .bottom, visibleFrame: visible)

        #expect(left.width == 1280 && right.width == 1281 && left.maxX == right.minX && right.maxX == visible.maxX)
        #expect(bottom.height == 707 && top.height == 708 && bottom.maxY == top.minY && top.maxY == visible.maxY)
    }
}
