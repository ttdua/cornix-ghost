import Foundation
import Testing
@testable import CornixGhost

@Suite struct KLEGeometryTests {
    private func fixtureKLE() throws -> Data {
        let layout = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
        return layout.kle
    }

    private func loadFixtureKeys() throws -> [KLEKey] {
        try KLEGeometry.keys(fromKLE: fixtureKLE())
    }

    private func key(_ row: Int, _ col: Int, in keys: [KLEKey]) -> KLEKey? {
        keys.first { $0.row == row && $0.col == col }
    }

    private func near(_ a: Double, _ b: Double) -> Bool {
        abs(a - b) < 0.01
    }

    private func synthetic(_ json: String) throws -> [KLEKey] {
        try KLEGeometry.keys(fromKLE: Data(json.utf8))
    }

    @Test func fixtureKeys() throws {
        let keys = try loadFixtureKeys()
        // 54 entries; the four encoder entries (label index 9 = "e") are dropped.
        #expect(keys.count == 50)
        #expect(Set(keys.map { "\($0.row),\($0.col)" }).count == 50)
    }

    @Test func rotatedThumb() throws {
        let keys = try loadFixtureKeys()
        let expected: [(row: Int, col: Int, x: Double, y: Double, angle: Double, ox: Double, oy: Double)] = [
            (3, 4, 4.5, 3.7, 11.93, 5, 4.75),
            (3, 5, 5.5, 3.65, 23, 5, 4.75),
            (7, 5, 7.64, 5.38, -23, 5, 4.75),
            (7, 4, 9.0, 3.75, -11.93, 9.25, 4.75),
        ]
        for item in expected {
            let found = try #require(key(item.row, item.col, in: keys))
            #expect(near(found.x, item.x), "\(item.row),\(item.col) x \(found.x)")
            #expect(near(found.y, item.y), "\(item.row),\(item.col) y \(found.y)")
            #expect(near(found.angle, item.angle))
            #expect(near(found.originX, item.ox))
            #expect(near(found.originY, item.oy))
        }
    }

    @Test func optionSkipped() throws {
        let keys = try synthetic(#"[["0,0\n\n\n0,1","0,1\n\n\n0,0"]]"#)
        #expect(keys.map { "\($0.row),\($0.col)" } == ["0,1"])
    }

    @Test func extraLabelKept() throws {
        let keys = try loadFixtureKeys()
        #expect(key(0, 0, in: keys) != nil)
    }

    @Test func halves() throws {
        let keys = try loadFixtureKeys()
        #expect(try #require(key(2, 0, in: keys)).isLeft)
        #expect(try #require(key(6, 0, in: keys)).isLeft == false)
    }

    @Test func widthAppliesToNextKey() throws {
        let keys = try synthetic(#"[[{"w":2},"0,0","0,1"]]"#)
        #expect(keys.count == 2)
        #expect(keys[0].w == 2)
        #expect(keys[1].x == 2)
        #expect(keys[1].w == 1)
    }
}
