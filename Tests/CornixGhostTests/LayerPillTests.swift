import Testing
@testable import CornixGhost

@Suite struct LayerPillTests {
    @Test func labelText() {
        #expect(LayerPill.label(layer: 0) == "LAYER 0")
        #expect(LayerPill.label(layer: 1) == "LAYER 1")
        #expect(LayerPill.label(layer: 12) == "LAYER 12")
    }
}
