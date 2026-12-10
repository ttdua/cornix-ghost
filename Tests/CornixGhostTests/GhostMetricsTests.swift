import Foundation
import Testing
@testable import CornixGhost

@Suite struct GhostMetricsTests {
    @Test func placeholder() {
        let m = GhostMetrics(scale: 1, layout: nil)
        #expect(m.boardSize == CGSize(width: 14 * m.unit, height: 5 * m.unit))
        #expect(GhostMetrics(scale: 1, layout: []).boardSize == m.boardSize)
    }

    @Test func plainKeysUseTheirBounds() {
        let keys = [
            KLEKey(row: 0, col: 0, x: 1, y: 2, w: 1, h: 1, angle: 0, originX: 0, originY: 0),
            KLEKey(row: 0, col: 1, x: 4, y: 3, w: 2, h: 1, angle: 0, originX: 0, originY: 0),
        ]
        let m = GhostMetrics(scale: 1, layout: keys)
        #expect(m.boardSize == CGSize(width: 5 * m.unit, height: 2 * m.unit))
        #expect(KeyBounds(keys: keys).minX == 1)
    }

    @Test func rotatedCornersExtendBounds() {
        // A unit key rotated 90° about its top-left corner covers x ∈ [-1, 0].
        let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 90, originX: 0, originY: 0)
        let b = KeyBounds(keys: [key])
        #expect(abs(b.minX - -1) < 1e-9 && abs(b.maxX) < 1e-9)
        #expect(abs(b.minY) < 1e-9 && abs(b.maxY - 1) < 1e-9)
    }

    @Test func fixtureBoardIsPlausible() throws {
        let layout = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
        let keys = try KLEGeometry.keys(fromKLE: layout.kle)
        let b = KeyBounds(keys: keys)
        print("fixture bounds: width \(b.width) height \(b.height) minX \(b.minX) minY \(b.minY)")
        #expect(b.width > 12 && b.width < 20)
        #expect(b.height > 3 && b.height < 8)
    }
}

@MainActor
@Suite struct GhostModelGeometryTests {
    @Test func fixtureCentreGapIsBetweenHalves() throws {
        let defaults = UserDefaults(suiteName: "GMG-\(UUID().uuidString)")!
        let model = GhostModel(settings: Settings(defaults: defaults))
        model.layout = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
        print("centre gap: minX \(model.centreGapMinX) width \(model.centreGap)")
        #expect(model.resolvedKeys.count == model.keys.count)
        #expect(model.centreGap >= 1 && model.centreGap < 8)
    }
}
