import Testing
@testable import CornixGhost

@Suite struct LayerNameCommitTests {
    @Test func commitTrimsOuterWhitespaceKeepsInner() {
        let r = LayerNames.setting("My Layer ", forLayer: 2, in: [:])
        #expect(r["2"] == "My Layer")
    }

    @Test func blankRemovesEntry() {
        #expect(LayerNames.setting("  ", forLayer: 1, in: ["1": "Nav", "2": "Num"]) == ["2": "Num"])
    }
}
