import Testing
@testable import CornixGhost

@Suite struct LayerTrackerTests {
    typealias Instant = ContinuousClock.Instant

    static let t0 = ContinuousClock.now
    static let a = MatrixPosition(row: 0, col: 0)
    static let b = MatrixPosition(row: 0, col: 1)
    static let c = MatrixPosition(row: 0, col: 2)

    // Codes: MO 0x5220, TG 0x5300, TO 0x5200, DF 0x5240, OSL 0x5280, TT 0x52C0, LT(n, kc) 0x4000 | n << 8 | kc.
    static func mo(_ n: Int) -> UInt16 { 0x5220 + UInt16(n) }
    static func tg(_ n: Int) -> UInt16 { 0x5260 + UInt16(n) }
    static func to(_ n: Int) -> UInt16 { 0x5200 + UInt16(n) }
    static func df(_ n: Int) -> UInt16 { 0x5240 + UInt16(n) }
    static func osl(_ n: Int) -> UInt16 { 0x5280 + UInt16(n) }
    static func tt(_ n: Int) -> UInt16 { 0x52C0 + UInt16(n) }
    static func lt(_ n: Int, _ kc: UInt16) -> UInt16 { 0x4000 | UInt16(n) << 8 | kc }
    static let kcA: UInt16 = 0x04
    static let shift: UInt16 = 0xE1

    /// 4 layers, 3 keys per layer; `rows[layer]` lists the codes at (0,0), (0,1), (0,2).
    static func keymap(_ layers: [[UInt16]]) -> [[[UInt16]]] {
        var all = layers
        while all.count < 4 { all.append([1, 1, 1]) }
        return all.map { [$0] }
    }

    static func at(_ ms: Int) -> Instant { t0 + .milliseconds(ms) }

    @Test func startsAtBase() {
        #expect(LayerTracker().activeLayer == 0)
    }

    @Test func momentaryHold() {
        let map = Self.keymap([[Self.mo(1), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func dfChangesDefault() {
        let map = Self.keymap([[Self.df(2), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func highestLayerWins() {
        let map = Self.keymap([[Self.mo(1), Self.mo(3), 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a, Self.b], at: Self.at(0), keymap: map)
        #expect(t.activeLayer == 3)
    }

    @Test func defaultAboveMomentary() {
        let map = Self.keymap([[Self.df(2), Self.mo(1), 5], [1, 1, 1], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(5), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func releasesBeforePresses() {
        // Layer 1 has KC_A at c; layer 0 has MO(2) at c. Release MO(1) and press c in one diff -> layer 0 meaning.
        let map = Self.keymap([[Self.mo(1), 4, Self.mo(2)], [1, 1, Self.kcA]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.c], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func transparentFallsThrough() {
        let map = Self.keymap([[Self.mo(1), 4, Self.mo(2)], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.a, Self.c], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func releaseUndoesPress() {
        let map = Self.keymap([[Self.mo(1), 4, 5], [1, Self.kcA, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.a, Self.b], at: Self.at(5), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 0)
        #expect(t.pressLayer(of: Self.b) == 1)
        t.apply(pressed: [], at: Self.at(15), keymap: map)
        #expect(t.activeLayer == 0)
        #expect(t.pressLayer(of: Self.b) == nil)
    }

    @Test func toggleOnPress() {
        let map = Self.keymap([[Self.tg(2), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 2)
        t.apply(pressed: [Self.a], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 0)
        t.apply(pressed: [], at: Self.at(15), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func toClears() {
        // a: TG(2), b: OSL(3), c: TO(1)
        let map = Self.keymap([[Self.tg(2), Self.osl(3), Self.to(1)], [1, 1, 1], [1, 1, 1], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(1), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(2), keymap: map)
        t.apply(pressed: [], at: Self.at(3), keymap: map)
        #expect(t.activeLayer == 3)
        t.apply(pressed: [Self.c], at: Self.at(4), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 1)
    }

    @Test func toLeavesHeldMomentary() {
        let map = Self.keymap([[Self.mo(2), Self.to(1), 5], [1, 1, 1], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.a, Self.b], at: Self.at(1), keymap: map)
        #expect(t.activeLayer == 2)
        t.apply(pressed: [Self.b], at: Self.at(2), keymap: map)
        #expect(t.activeLayer == 1)
    }

    @Test func transparentEverywhereFallsToBase() {
        // DF(2) active; c is KC_TRNS on 2 and MO(3) on 0.
        let map = Self.keymap([[Self.df(2), 4, Self.mo(3)], [1, 1, 1], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(1), keymap: map)
        #expect(t.activeLayer == 2)
        t.apply(pressed: [Self.c], at: Self.at(2), keymap: map)
        #expect(t.activeLayer == 3)
        t.apply(pressed: [], at: Self.at(3), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func oneShotModIgnored() {
        let osm: UInt16 = 0x52A1
        let map = Self.keymap([[Self.osl(1), osm, 5], [1, osm, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(1), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(2), keymap: map)
        t.apply(pressed: [], at: Self.at(3), keymap: map)
        #expect(t.activeLayer == 1)
    }

    @Test func oneShotConsumedByLayerKey() {
        let map = Self.keymap([[Self.osl(1), 4, 5], [1, Self.mo(2), 1], [1, 1, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(1), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(2), keymap: map)
        #expect(t.activeLayer == 2)
        t.apply(pressed: [], at: Self.at(3), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func oneShotConsumedByWrappedModifier() {
        let lguiC: UInt16 = 0x0806
        let map = Self.keymap([[Self.osl(1), 4, 5], [1, lguiC, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(1), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(2), keymap: map)
        t.apply(pressed: [], at: Self.at(3), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func oneShotUntilKeyReleased() {
        let map = Self.keymap([[Self.osl(1), Self.kcA, 5], [1, Self.kcA, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [Self.b], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [], at: Self.at(15), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func oneShotIgnoresModifier() {
        let map = Self.keymap([[Self.osl(1), Self.shift, 5], [1, Self.shift, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [], at: Self.at(5), keymap: map)
        t.apply(pressed: [Self.b], at: Self.at(10), keymap: map)
        t.apply(pressed: [], at: Self.at(15), keymap: map)
        #expect(t.activeLayer == 1)
    }

    @Test func heldOneShotIsMomentary() {
        let map = Self.keymap([[Self.osl(1), Self.kcA, 5], [1, Self.kcA, 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.a, Self.b], at: Self.at(5), keymap: map)
        t.apply(pressed: [Self.a], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [], at: Self.at(15), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func layerTapTap() {
        let map = Self.keymap([[Self.lt(1, Self.kcA), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        #expect(t.deadline == Self.at(200))
        t.apply(pressed: [], at: Self.at(100), keymap: map)
        #expect(t.activeLayer == 0)
        #expect(t.deadline == nil)
    }

    @Test func layerTapHold() {
        let map = Self.keymap([[Self.lt(1, Self.kcA), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.expire(at: Self.at(199))
        #expect(t.activeLayer == 0)
        t.expire(at: Self.at(200))
        #expect(t.activeLayer == 1)
        #expect(t.deadline == nil)
    }

    @Test func layerTapReleaseAfterHold() {
        let map = Self.keymap([[Self.lt(1, Self.kcA), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.expire(at: Self.at(200))
        t.apply(pressed: [], at: Self.at(300), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func layerTapInterrupted() {
        let map = Self.keymap([[Self.lt(1, Self.kcA), 4, 5], [1, Self.mo(3), 1]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.apply(pressed: [Self.a, Self.b], at: Self.at(50), keymap: map)
        #expect(t.pressLayer(of: Self.b) == 1)
        #expect(t.activeLayer == 3) // b resolved on layer 1 as MO(3)
    }

    @Test func tapToggleFiveTaps() {
        let map = Self.keymap([[Self.tt(2), 4, 5]])
        var t = LayerTracker()
        for i in 0..<5 {
            t.apply(pressed: [Self.a], at: Self.at(i * 100), keymap: map)
            t.apply(pressed: [], at: Self.at(i * 100 + 50), keymap: map)
            #expect(t.activeLayer == (i == 4 ? 2 : 0))
        }
        #expect(t.deadline == nil)
    }

    @Test func tapToggleSingleTapWhenOn() {
        let map = Self.keymap([[Self.tt(2), 4, 5]])
        var t = LayerTracker()
        for i in 0..<5 {
            t.apply(pressed: [Self.a], at: Self.at(i * 100), keymap: map)
            t.apply(pressed: [], at: Self.at(i * 100 + 50), keymap: map)
        }
        t.apply(pressed: [Self.a], at: Self.at(2000), keymap: map)
        t.apply(pressed: [], at: Self.at(2050), keymap: map)
        #expect(t.activeLayer == 2)
    }

    @Test func tapToggleHeld() {
        let map = Self.keymap([[Self.tt(2), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        #expect(t.activeLayer == 2)
        #expect(t.deadline == nil)
        t.apply(pressed: [], at: Self.at(1000), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func slowTapsDoNotToggle() {
        let map = Self.keymap([[Self.tt(2), 4, 5]])
        var t = LayerTracker()
        for i in 0..<5 {
            t.apply(pressed: [Self.a], at: Self.at(i * 1000), keymap: map)
            t.apply(pressed: [], at: Self.at(i * 1000 + 50), keymap: map)
        }
        #expect(t.activeLayer == 0)
    }

    @Test func resetLayersKeepsBaseline() {
        let map = Self.keymap([[Self.mo(1), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.resetLayers()
        #expect(t.activeLayer == 0)
        t.apply(pressed: [Self.a], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 0)
        t.apply(pressed: [], at: Self.at(10), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func resetAllClearsBaseline() {
        let map = Self.keymap([[Self.mo(1), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        t.resetAll()
        t.apply(pressed: [Self.a], at: Self.at(5), keymap: map)
        #expect(t.activeLayer == 1)
    }

    @Test func ignoresLayerOutsideLayout() {
        let map = Self.keymap([[Self.mo(9), 4, 5]])
        var t = LayerTracker()
        t.apply(pressed: [Self.a], at: Self.at(0), keymap: map)
        #expect(t.activeLayer == 0)
    }
}

@Suite struct LayerTrackerFixtureTests {
    static let mo1 = MatrixPosition(row: 3, col: 4)
    static let mo3 = MatrixPosition(row: 3, col: 3)
    static let q = MatrixPosition(row: 0, col: 1)
    static let ctrl = MatrixPosition(row: 3, col: 0)

    @Test func fixtureMomentary() throws {
        let map = try LayerActionFixtureTests.keymap()
        var t = LayerTracker()
        t.apply(pressed: [Self.mo1], at: LayerTrackerTests.at(0), keymap: map)
        #expect(t.activeLayer == 1)
        t.apply(pressed: [Self.mo1, Self.mo3], at: LayerTrackerTests.at(5), keymap: map)
        #expect(t.activeLayer == 3)
        t.apply(pressed: [], at: LayerTrackerTests.at(10), keymap: map)
        #expect(t.activeLayer == 0)
    }

    @Test func fixtureHeldKeyKeepsLayer() throws {
        var map = try LayerActionFixtureTests.keymap()
        map[0][3][0] = LayerTrackerTests.mo(2) // KC_TRNS on layer 1 falls through to this
        var t = LayerTracker()
        t.apply(pressed: [Self.mo1], at: LayerTrackerTests.at(0), keymap: map)
        t.apply(pressed: [Self.mo1, Self.q, Self.ctrl], at: LayerTrackerTests.at(5), keymap: map)
        #expect(t.pressLayer(of: Self.q) == 1)
        #expect(t.pressLayer(of: Self.ctrl) == 1)
        #expect(t.activeLayer == 2) // ctrl fell through KC_TRNS to MO(2)
        t.apply(pressed: [Self.q, Self.ctrl], at: LayerTrackerTests.at(10), keymap: map)
        #expect(t.activeLayer == 2)
        #expect(t.pressLayer(of: Self.q) == 1)
        t.apply(pressed: [Self.q], at: LayerTrackerTests.at(12), keymap: map)
        #expect(t.activeLayer == 0)
        t.apply(pressed: [], at: LayerTrackerTests.at(15), keymap: map)
        #expect(t.pressLayer(of: Self.q) == nil)
    }
}
