import XCTest
@testable import CornixGhost

final class GeometryTests: XCTestCase {
    func testKeyCounts() {
        XCTAssertEqual(KeyboardGeometry.voyager.keyCount, 52)
        XCTAssertEqual(KeyboardGeometry.moonlander.keyCount, 72)
        XCTAssertEqual(KeyboardGeometry.all.map(\.id), ["voyager", "moonlander"])
    }

    func testKeysAreInOryxOrderWithTheLeftHalfFirst() {
        for geometry in KeyboardGeometry.all {
            XCTAssertEqual(geometry.keys.map(\.index), Array(0..<geometry.keyCount), geometry.id)
            XCTAssertEqual(geometry.rightHalfStart, geometry.keyCount / 2, geometry.id)
            for index in 0..<geometry.keyCount {
                XCTAssertEqual(geometry.key(index)?.index, index, geometry.id)
            }
            XCTAssertNil(geometry.key(geometry.keyCount), geometry.id)
            XCTAssertNil(geometry.key(-1), geometry.id)
        }
    }

    /// The firmware reports key presses as row and column; each must find exactly its key.
    func testEveryKeyIsFoundByItsMatrixPosition() {
        for geometry in KeyboardGeometry.all {
            XCTAssertEqual(Set(geometry.keys.map { $0.row * 32 + $0.col }).count, geometry.keyCount, geometry.id)
            for key in geometry.keys {
                XCTAssertEqual(geometry.index(row: key.row, col: key.col), key.index, "\(geometry.id) key \(key.index)")
            }
            XCTAssertNil(geometry.index(row: 31, col: 31), geometry.id)
        }
        XCTAssertEqual(KeyboardGeometry.voyager.index(row: 0, col: 1), 0)
        XCTAssertNil(KeyboardGeometry.voyager.index(row: 0, col: 0))
        XCTAssertEqual(KeyboardGeometry.moonlander.index(row: 0, col: 0), 0)
    }

    func testKeysStayInsideTheBoardAndOffEachOther() {
        for geometry in KeyboardGeometry.all {
            let board = CGRect(x: 0, y: 0, width: geometry.width, height: geometry.height)
            let frames = geometry.keys.map(geometry.frame)
            for (i, frame) in frames.enumerated() {
                XCTAssertTrue(board.insetBy(dx: -0.001, dy: -0.001).contains(frame), "\(geometry.id) key \(i) \(frame)")
                XCTAssertEqual(geometry.center(geometry.keys[i]), CGPoint(x: frame.midX, y: frame.midY))
                for (j, other) in frames.enumerated().dropFirst(i + 1) {
                    let overlap = frame.intersection(other)
                    XCTAssertTrue(overlap.isNull || overlap.width * overlap.height < 0.001, "\(geometry.id) keys \(i) and \(j) overlap")
                }
            }
        }
    }

    func testTheRightHalfIsPulledIn() {
        let voyager = KeyboardGeometry.voyager
        let left = voyager.keys[0], right = voyager.keys[voyager.rightHalfStart]
        XCTAssertEqual(voyager.displayX(left), left.x)
        XCTAssertEqual(voyager.displayX(right), right.x - voyager.splitTighten)
    }

    func testMatchingByName() {
        XCTAssertEqual(KeyboardGeometry.matching("voyager")?.id, "voyager")
        XCTAssertEqual(KeyboardGeometry.matching("ZSA Voyager")?.id, "voyager")
        XCTAssertEqual(KeyboardGeometry.matching("Moonlander Mark I")?.id, "moonlander")
        XCTAssertNil(KeyboardGeometry.matching("ErgoDox EZ"))
        XCTAssertNil(KeyboardGeometry.matching(nil))
    }

    func testAnUnknownBoardGetsTheBadgeOnly() {
        let board = KeyboardGeometry.badgeOnly(name: "Planck")
        XCTAssertTrue(board.isBadgeOnly)
        XCTAssertEqual(board.keyCount, 0)
        XCTAssertEqual(board.width, 3)
        XCTAssertEqual(board.height, 1.6)
        XCTAssertFalse(KeyboardGeometry.voyager.isBadgeOnly)
    }

    func testTheTrackballInTheMiddleSitsInTheGap() {
        for geometry in KeyboardGeometry.all {
            XCTAssertEqual(geometry.trackballAnchor(.middle), geometry.trackballMiddle, geometry.id)
            XCTAssertEqual(geometry.trackballAnchor(.left), geometry.trackballLeft, geometry.id)
            XCTAssertEqual(geometry.trackballAnchor(.right), geometry.trackballRight, geometry.id)
            XCTAssertTrue(geometry.centerGap.contains(geometry.trackballMiddle), geometry.id)
        }
    }
}
