import Testing
@testable import CornixGhost

@Suite struct KeycodeLegendsTests {
    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    private func legend(_ code: UInt16, custom: [CustomKeycode] = []) -> Legend {
        KeycodeLegends.legend(for: code, custom: custom)
    }

    @Test func basicAndModifiedKeysShowLegends() {
        #expect(legend(0x0014).text == "Q")
        #expect(legend(0x0004).text == "A")
        #expect(legend(0x0806).text == "⌘C")
    }

    @Test func rightHandModifierShowsRightMarker() {
        #expect(legend(0x1104).text == "R⌃A")
        #expect(legend(0x0104).text == "⌃A")
    }

    @Test func layerKeysCarryTargetLayer() {
        #expect(legend(0x5221) == Legend(text: "MO(1)", targetLayer: 1))
        #expect(legend(0x5200) == Legend(text: "TO(0)", targetLayer: 0))
        #expect(legend(0x52C3) == Legend(text: "TT(3)", targetLayer: 3))
    }

    @Test func customKeycodeShowsShortName() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E00, custom: custom).text == "BT0")
    }

    @Test func multiLineShortNameKeepsBothLines() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E03, custom: custom).text == "Next\nBT")
    }

    @Test func macroKeycodeShowsMacroNumber() {
        #expect(legend(0x7703) == Legend(text: "M3"))
    }

    @Test func f13ShowsF13() {
        #expect(legend(0x0068) == Legend(text: "F13"))
    }

    @Test func mediaKeyShowsVolumeUp() {
        #expect(legend(0x00A9) == Legend(text: "Vol+"))
    }

    @Test func transparentAndNoneKeys() {
        #expect(legend(0x0001) == Legend(text: "", isTransparent: true))
        #expect(legend(0x0000) == Legend(text: ""))
    }

    @Test func customKeycodeOutOfRangeFallsBackToHex() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E09, custom: custom) == Legend(text: "0x7E09"))
    }

    @Test func tapHoldKeysShowTapKey() {
        #expect(legend(0x4204) == Legend(text: "A", targetLayer: 2))
        #expect(legend(0x2104) == Legend(text: "A"))
        #expect(legend(0x52A2) == Legend(text: "⇧"))
    }

    @Test func oneShotRightHandModShowsRightMarker() {
        #expect(legend(0x52B1) == Legend(text: "R⌃"))
    }

    @Test func oneShotWithoutModsFallsBackToHex() {
        #expect(legend(0x52A0) == Legend(text: "0x52A0"))
        #expect(legend(0x52B0) == Legend(text: "0x52B0"))
    }

    @Test func unknownKeycodeFallsBackToHex() {
        #expect(legend(0xFFFF) == Legend(text: "0xFFFF"))
        #expect(legend(0x7F00) == Legend(text: "0x7F00"))
        #expect(legend(0x5000) == Legend(text: "0x5000"))
    }

    @Test func everyOtherKeycodeHasVisibleText() {
        let blank = (UInt16.min...UInt16.max).filter { code in
            code > 0x0001 && legend(code).text.isEmpty
        }
        #expect(blank.isEmpty)
    }

    @Test func fixtureLayer0Legends() throws {
        let layout = try fixtureLayout()
        func text(_ row: Int, _ col: Int) -> String {
            legend(layout.keymap[0][row][col], custom: layout.customKeycodes).text
        }
        #expect(text(0, 1) == "Q")
        #expect(text(3, 4) == "MO(1)")
        #expect(text(1, 1) == "A")
        #expect(text(1, 2) == "S")
    }

    @Test func fixtureLayer3CustomKey() throws {
        let layout = try fixtureLayout()
        let code = layout.keymap[3][3][2]
        #expect(code == 0x7E00)
        #expect(legend(code, custom: layout.customKeycodes) == Legend(text: "BT0"))
    }
}
