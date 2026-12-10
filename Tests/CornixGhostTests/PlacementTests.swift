import XCTest
@testable import CornixGhost

/// Anchors, margins and the choice of screen; `shared/placement.json` covers `origin`.
final class PlacementTests: XCTestCase {
    private let desk = CGRect(x: 0, y: 0, width: 2560, height: 1415)
    private let laptop = CGRect(x: 0, y: 0, width: 1512, height: 944)
    private let size = CGSize(width: 900, height: 360)

    func testAnchorsFromRowsAndColumns() {
        for anchor in ScreenAnchor.allCases {
            XCTAssertEqual(ScreenAnchor(horizontal: anchor.horizontal, vertical: anchor.vertical), anchor)
        }
    }

    func testADraggedFrameComesBackWhereItWas() {
        // Near the bottom right, not at a menu position.
        let frame = CGRect(x: 1500, y: 1000, width: size.width, height: size.height)
        let placement = Placement.nearest(to: frame, in: desk)
        XCTAssertEqual(placement, Placement(anchor: .bottomRight, marginX: 160, marginY: 55))
        XCTAssertEqual(placement.origin(in: desk, size: size), frame.origin)
        XCTAssertNil(placement.menuAnchor)
    }

    func testCloseToTheMiddleSnapsToTheCentre() {
        let frame = CGRect(x: desk.midX - size.width / 2 + 9, y: 30, width: size.width, height: size.height)
        let placement = Placement.nearest(to: frame, in: desk)
        XCTAssertEqual(placement.anchor, .top)
        XCTAssertEqual(placement.marginY, 30)
        XCTAssertEqual(placement.origin(in: desk, size: size).x, desk.midX - size.width / 2)
    }

    func testTheSamePlacementOnASmallerScreen() {
        // Bottom right on the desk monitor is bottom right on the laptop.
        let placement = Placement.nearest(to: CGRect(x: 1620, y: 1015, width: size.width, height: size.height), in: desk)
        XCTAssertEqual(placement, .at(.bottomRight))
        XCTAssertEqual(placement.origin(in: laptop, size: size), CGPoint(x: 572, y: 544))
    }

    func testAMarginTooLargeForTheScreenIsCutShort() {
        let placement = Placement(anchor: .topLeft, marginX: 1400, marginY: 800)
        XCTAssertEqual(placement.origin(in: desk, size: size), CGPoint(x: 1400, y: 800))
        XCTAssertEqual(placement.clampedOrigin(in: laptop, size: size), CGPoint(x: 612, y: 584))
        // A window larger than the screen starts at its top-left corner.
        let huge = CGSize(width: 2000, height: 1000)
        XCTAssertEqual(Placement.at(.bottomRight).clampedOrigin(in: laptop, size: huge), CGPoint(x: 0, y: 0))
    }

    func testTheMenuShowsOnlyItsOwnPositions() {
        XCTAssertEqual(Placement.at(.topRight).menuAnchor, .topRight)
        XCTAssertEqual(Placement.ghostDefault.menuAnchor, .bottom) // the margin of a centred axis doesn't count
        XCTAssertNil(Placement.hudDefault.menuAnchor)
        XCTAssertEqual(Placement(anchor: .center, marginX: 7, marginY: 7).menuAnchor, .center)
    }

    func testTheGhostWaitsOnTheMainScreenAndGoesBack() {
        let monitor = "monitor", builtIn = "built-in"
        // At the desk: the laptop's display is the main one, the ghost is on the monitor.
        XCTAssertEqual(ScreenChoice.index(preferred: monitor, connected: [builtIn, monitor]), 1)
        // Unplugged: the main screen, and the preference isn't touched.
        XCTAssertEqual(ScreenChoice.index(preferred: monitor, connected: [builtIn]), 0)
        // Plugged in again, whatever order the screens come in.
        XCTAssertEqual(ScreenChoice.index(preferred: monitor, connected: [monitor, builtIn]), 0)
        XCTAssertEqual(ScreenChoice.index(preferred: nil, connected: [builtIn, monitor]), 0)
    }
}
