import Testing
@testable import CornixGhost

@Suite struct KeycodeLegendsTests {
    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    private func legend(_ code: UInt16, custom: [CustomKeycode] = []) -> Legend {
        KeycodeLegends.legend(for: code, custom: custom)
    }

    private func icon(_ code: UInt16) -> KeyIcon? {
        if case .icon(let icon) = legend(code).face { return icon }
        return nil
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

    @Test func shiftedSymbols() {
        // LSFT(1), LSFT(2), LSFT(GRV), LSFT(BSLS), RSFT(MINS)
        #expect(legend(0x021E).text == "!")
        #expect(legend(0x021F).text == "@")
        #expect(legend(0x0235).text == "~")
        #expect(legend(0x0231).text == "|")
        #expect(legend(0x122D).text == "_")
    }

    @Test func shiftWithOtherModifierOrNoShiftedForm() {
        #expect(legend(0x0A21).text == "⇧⌘4")
        #expect(legend(0x0250).text == "⇧←")
    }

    @Test func layerKeysCarryTargetAndOperation() {
        #expect(legend(0x5221) == Legend(face: .icon(.layerMomentary), targetLayer: 1, layerOp: .mo))
        #expect(legend(0x5200) == Legend(face: .icon(.layerTo), targetLayer: 0, layerOp: .to))
        #expect(legend(0x52C3) == Legend(face: .icon(.layerTapToggle), targetLayer: 3, layerOp: .tt))
        #expect(legend(0x5262) == Legend(face: .icon(.layerToggle), targetLayer: 2, layerOp: .tg))
        #expect(legend(0x5241) == Legend(face: .icon(.layerDefault), targetLayer: 1, layerOp: .df))
        #expect(legend(0x5283) == Legend(face: .icon(.layerOneShot), targetLayer: 3, layerOp: .osl))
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
        #expect(legend(0x7703) == Legend(face: .text("M3")))
    }

    @Test func f13ShowsF13() {
        #expect(legend(0x0068) == Legend(face: .text("F13")))
    }

    @Test func transparentAndNoneKeys() {
        #expect(legend(0x0001) == Legend(face: .text(""), isTransparent: true))
        #expect(legend(0x0000) == Legend(face: .text("")))
    }

    @Test func customKeycodeOutOfRangeFallsBackToHex() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E09, custom: custom) == Legend(face: .text("0x7E09"), isFallback: true))
    }

    @Test func tapAndHoldKeys() {
        #expect(legend(0x4204) == Legend(face: .text("A"), targetLayer: 2, layerOp: .lt))
        #expect(legend(0x2104) == Legend(face: .text("A"), caption: "⌃"))
        #expect(legend(0x52A2) == Legend(face: .icon(.shift)))
    }

    @Test func wrappedIconKeysAndRightHandModifiers() {
        #expect(legend(0x412C) == Legend(face: .icon(.space), targetLayer: 1, layerOp: .lt))
        #expect(legend(0x2129) == Legend(face: .icon(.escape), caption: "⌃"))
        #expect(legend(0x00E5) == Legend(face: .icon(.shift), caption: "R"))
        #expect(legend(0x52A3) == Legend(face: .text("⇧⌃")))
        #expect(legend(0x52B1) == Legend(face: .icon(.control), caption: "R"))
    }

    @Test func iconKeys() {
        let expected: [(UInt16, KeyIcon)] = [
            (0x00E1, .shift), (0x00E0, .control), (0x00E2, .option), (0x00E3, .command), (0x0039, .capsLock),
            (0x002A, .backspace), (0x004C, .delete), (0x0028, .enter), (0x002B, .tab), (0x0029, .escape),
            (0x002C, .space), (0x0052, .arrowUp), (0x0051, .arrowDown), (0x0050, .arrowLeft),
            (0x004F, .arrowRight), (0x004A, .home), (0x004D, .end), (0x004B, .pageUp), (0x004E, .pageDown),
            (0x00B0, .eject), (0x0046, .printScreen),
        ]
        for (code, icon) in expected {
            #expect(legend(code) == Legend(face: .icon(icon)), "code \(code)")
        }
    }

    @Test func mediaAndSystemKeys() {
        let expected: [(UInt16, KeyIcon)] = [
            (0x00AE, .playPause), (0x00AB, .next), (0x00AC, .previous), (0x00A9, .volumeUp),
            (0x00AA, .volumeDown), (0x00A8, .mute), (0x00BD, .brightnessUp), (0x00BE, .brightnessDown),
        ]
        for (code, icon) in expected {
            #expect(icon == self.icon(code), "code \(code)")
        }
        #expect(legend(0x00D3) == Legend(face: .text("Btn3")))
        #expect(legend(0x00A5) == Legend(face: .text("Power")))
    }

    @Test func unknownKeycodeIsFlaggedHex() {
        #expect(legend(0xFFFF) == Legend(face: .text("0xFFFF"), isFallback: true))
        #expect(legend(0x7F00) == Legend(face: .text("0x7F00"), isFallback: true))
        #expect(legend(0x5000) == Legend(face: .text("0x5000"), isFallback: true))
        #expect(legend(0x52A0) == Legend(face: .text("0x52A0"), isFallback: true))
        #expect(legend(0x52B0) == Legend(face: .text("0x52B0"), isFallback: true))
    }

    @Test func everyOtherKeycodeHasAFace() {
        let blank = (UInt16.min...UInt16.max).filter { code in
            code > 0x0001 && legend(code).text.isEmpty && icon(code) == nil
                && !KeycodeLegends.Range.layerKeys.contains(code)
        }
        #expect(blank.isEmpty)
    }

    @Test func fixtureLayerZeroPositions() throws {
        let layout = try fixtureLayout()
        func at(_ row: Int, _ col: Int) -> Legend {
            legend(layout.keymap[0][row][col], custom: layout.customKeycodes)
        }
        #expect(at(0, 1).text == "Q")
        #expect(at(3, 4) == Legend(face: .icon(.layerMomentary), targetLayer: 1, layerOp: .mo))
        #expect(at(1, 1).text == "A")
        #expect(at(1, 2).text == "S")
    }

    @Test func fixtureCustomKeyOnLayerThree() throws {
        let layout = try fixtureLayout()
        let code = layout.keymap[3][3][2]
        #expect(code == 0x7E00)
        #expect(legend(code, custom: layout.customKeycodes) == Legend(face: .text("BT0")))
    }
}
