import CoreGraphics
import Testing
@testable import CornixGhost

/// Anchors, margins and the choice of screen.
@Suite struct PlacementTests {
    private let desk = CGRect(x: 0, y: 0, width: 2560, height: 1415)
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 944)
    private let size = CGSize(width: 900, height: 360)

    @Test func anchorsFromRowsAndColumns() {
        for anchor in ScreenAnchor.allCases {
            #expect(ScreenAnchor(horizontal: anchor.horizontal, vertical: anchor.vertical) == anchor)
        }
    }

    @Test func aDraggedFrameComesBackWhereItWas() {
        // Near the bottom right, not at a menu position.
        let frame = CGRect(x: 1500, y: 1000, width: size.width, height: size.height)
        let placement = Placement.nearest(to: frame, in: desk)
        #expect(placement == Placement(anchor: .bottomRight, marginX: 160, marginY: 55))
        #expect(placement.origin(in: desk, size: size) == frame.origin)
        #expect(placement.menuAnchor == nil)
    }

    @Test func closeToTheMiddleSnapsToTheCentre() {
        let frame = CGRect(x: desk.midX - size.width / 2 + 9, y: 30, width: size.width, height: size.height)
        let placement = Placement.nearest(to: frame, in: desk)
        #expect(placement.anchor == .top)
        #expect(placement.marginY == 30)
        #expect(placement.origin(in: desk, size: size).x == desk.midX - size.width / 2)
    }

    @Test func theSamePlacementOnASmallerScreen() {
        // Bottom right on the desk monitor is bottom right on the laptop.
        let placement = Placement.nearest(to: CGRect(x: 1620, y: 1015, width: size.width, height: size.height), in: desk)
        #expect(placement == .at(.bottomRight))
        #expect(placement.origin(in: laptop, size: size) == CGPoint(x: 572, y: 544))
    }

    @Test func aMarginTooLargeForTheScreenIsCutShort() {
        let placement = Placement(anchor: .topLeft, marginX: 1400, marginY: 800)
        #expect(placement.origin(in: desk, size: size) == CGPoint(x: 1400, y: 800))
        #expect(placement.clampedOrigin(in: laptop, size: size) == CGPoint(x: 612, y: 584))
        // A window larger than the screen starts at its top-left corner.
        let huge = CGSize(width: 2000, height: 1000)
        #expect(Placement.at(.bottomRight).clampedOrigin(in: laptop, size: huge) == CGPoint(x: 0, y: 0))
    }

    @Test func theMenuShowsOnlyItsOwnPositions() {
        #expect(Placement.at(.topRight).menuAnchor == .topRight)
        #expect(Placement.ghostDefault.menuAnchor == .bottom) // the margin of a centred axis doesn't count
        #expect(Placement.hudDefault.menuAnchor == nil)
        #expect(Placement(anchor: .center, marginX: 7, marginY: 7).menuAnchor == .center)
    }

    @Test func theGhostWaitsOnTheMainScreenAndGoesBack() {
        let monitor = "monitor", builtIn = "built-in"
        // At the desk: the laptop's display is the main one, the ghost is on the monitor.
        #expect(ScreenChoice.index(preferred: monitor, connected: [builtIn, monitor]) == 1)
        // Unplugged: the main screen, and the preference isn't touched.
        #expect(ScreenChoice.index(preferred: monitor, connected: [builtIn]) == 0)
        // Plugged in again, whatever order the screens come in.
        #expect(ScreenChoice.index(preferred: monitor, connected: [monitor, builtIn]) == 0)
        #expect(ScreenChoice.index(preferred: nil, connected: [builtIn, monitor]) == 0)
    }
}
