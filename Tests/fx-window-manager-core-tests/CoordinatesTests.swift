import CoreGraphics
import Testing
import fx_window_manager_core

@Suite struct CoordinatesTests {

    @Test func pointOnTheMainScreen() {
        #expect(Coordinates.accessibilityPoint(fromAppKit: CGPoint(x: 10, y: 982), mainScreenHeight: 982) == CGPoint(x: 10, y: 0))
        #expect(Coordinates.accessibilityPoint(fromAppKit: CGPoint(x: 10, y: 0),   mainScreenHeight: 982) == CGPoint(x: 10, y: 982))
    }

    /// The left half of a laptop screen with the Dock at the bottom: its top sits under the 33-point menu bar.
    @Test func rectOnTheMainScreen() {
        let appKit = CGRect(x: 0, y: 70, width: 756, height: 879)
        let ax     = CGRect(x: 0, y: 33, width: 756, height: 879)

        #expect(Coordinates.accessibilityRect(fromAppKit: appKit, mainScreenHeight: 982) == ax)
        #expect(Coordinates.appKitRect(fromAccessibility: ax, mainScreenHeight: 982) == appKit)
    }

    /// A screen above the main one has negative y in Accessibility coordinates, one below has y past its height.
    @Test func rectsOnOtherScreens() {
        let above = CGRect(x: 0, y: 982,  width: 2560, height: 1440)
        let below = CGRect(x: 0, y: -1080, width: 1920, height: 1080)

        #expect(Coordinates.accessibilityRect(fromAppKit: above, mainScreenHeight: 982) == CGRect(x: 0, y: -1440, width: 2560, height: 1440))
        #expect(Coordinates.accessibilityRect(fromAppKit: below, mainScreenHeight: 982) == CGRect(x: 0, y: 982,   width: 1920, height: 1080))
    }

    @Test func roundTrip() {
        let rect = CGRect(x: -1920, y: 123.5, width: 640.25, height: 480)
        let back = Coordinates.appKitRect(fromAccessibility: Coordinates.accessibilityRect(fromAppKit: rect, mainScreenHeight: 1117), mainScreenHeight: 1117)
        #expect(back == rect)
    }

    @Test func logDescription() {
        #expect(CGRect(x: 0, y: 33, width: 756, height: 879).logDescription == "0,33 756x879")
        #expect(CGRect(x: -1920, y: -0.4, width: 640.6, height: 480).logDescription == "-1920,0 641x480")
    }
}


@Suite struct ScreensTests {

    private let main  = CGRect(x: 0,    y: 0,    width: 1512, height: 982)
    private let right = CGRect(x: 1512, y: -300, width: 2560, height: 1440)

    @Test func findsTheScreenUnderTheCursor() {
        #expect(Screens.index(containing: CGPoint(x: 700,  y: 500),  in: [main, right]) == 0)
        #expect(Screens.index(containing: CGPoint(x: 2000, y: -100), in: [main, right]) == 1)
        #expect(Screens.index(containing: CGPoint(x: 700,  y: -100), in: [main, right]) == nil)
    }

    /// `NSMouseInRect`'s rule: the left and top edges are in, the right and bottom edges out.
    @Test func edges() {
        #expect(Screens.index(containing: CGPoint(x: 0,    y: 982), in: [main]) == 0)
        #expect(Screens.index(containing: CGPoint(x: 1512, y: 500), in: [main]) == nil)
        #expect(Screens.index(containing: CGPoint(x: 700,  y: 0),   in: [main]) == nil)
        #expect(Screens.index(containing: CGPoint(x: 1512, y: 500), in: [main, right]) == 1)
    }
}
