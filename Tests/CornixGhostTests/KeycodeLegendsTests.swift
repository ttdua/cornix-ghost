import Testing
@testable import CornixGhost

@Suite struct KeycodeLegendsTests {
    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    private func legend(_ code: UInt16, custom: [CustomKeycode] = []) -> Legend {
        KeycodeLegends.legend(for: code, custom: custom)
    }

    @Test func basicAndModified() {
        #expect(legend(0x0014).text == "Q")
        #expect(legend(0x0004).text == "A")
        #expect(legend(0x0806).text == "⌘C")
    }

    @Test func layerKey() {
        #expect(legend(0x5221) == Legend(text: "MO(1)", targetLayer: 1))
        #expect(legend(0x5200).targetLayer == 0)
        #expect(legend(0x52C3) == Legend(text: "TT(3)", targetLayer: 3))
    }

    @Test func customKeycode() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E00, custom: custom).text == "BT0")
    }

    @Test func multiLine() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E03, custom: custom).text == "Next\nBT")
    }

    @Test func transNo() {
        #expect(legend(0x0001).isTransparent)
        #expect(legend(0x0000) == Legend(text: ""))
    }

    @Test func customOutOfRange() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E09, custom: custom).text == "0x7E09")
    }

    @Test func tapHold() {
        #expect(legend(0x4204) == Legend(text: "A", targetLayer: 2))
        #expect(legend(0x2104).text == "A")
        #expect(legend(0x52A2).text == "⇧")
    }

    @Test func unknown() {
        #expect(legend(0xFFFF).text == "0xFFFF")
        #expect(legend(0x7F00).text == "0x7F00")
        #expect(legend(0x5000).text == "0x5000")
    }

    @Test func fixtureLayer0() throws {
        let layout = try fixtureLayout()
        func text(_ row: Int, _ col: Int) -> String {
            legend(layout.keymap[0][row][col], custom: layout.customKeycodes).text
        }
        #expect(text(0, 1) == "Q")
        #expect(text(3, 4) == "MO(1)")
        #expect(text(1, 1) == "A")
        #expect(text(1, 2) == "S")
    }

    @Test func fixtureLayer3() throws {
        let layout = try fixtureLayout()
        let code = layout.keymap[3][3][2]
        #expect(code == 0x7E00)
        #expect(legend(code, custom: layout.customKeycodes).text == "BT0")
    }
}
