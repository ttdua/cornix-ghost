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
        #expect(legend(0x0806) == Legend(face: .text("C"), caption: "⌘"))
    }

    @Test func rightHandModifierShowsRightMarker() {
        #expect(legend(0x1104) == Legend(face: .text("A"), caption: "R⌃"))
        #expect(legend(0x0104) == Legend(face: .text("A"), caption: "⌃"))
    }

    @Test func shiftedSymbols() {
        // LSFT(1), LSFT(2), LSFT(GRV), LSFT(BSLS), RSFT(MINS)
        #expect(legend(0x021E).text == "!")
        #expect(legend(0x021F).text == "@")
        #expect(legend(0x0235).text == "~")
        #expect(legend(0x0231).text == "|")
        #expect(legend(0x122D).text == "_")
        for code: UInt16 in [0x021E, 0x021F, 0x0235, 0x0231, 0x122D] {
            #expect(legend(code).caption == nil)
        }
    }

    @Test func shiftWithOtherModifierOrNoShiftedForm() {
        #expect(legend(0x0A23) == Legend(face: .text("6"), caption: "⇧⌘"))
        #expect(legend(0x0251) == Legend(face: .icon(.arrowDown), caption: "⇧"))
    }

    @Test func fixtureChordsHaveIconFirstLegend() {
        let expected: [(UInt16, KeyIcon, String?)] = [
            (0x082C, .spotlight, nil), (0x092C, .emoji, nil), (0x0152, .missionControl, nil),
            (0x0A21, .crop, "Crop"), (0x0A22, .shot, "Shot"),
            (0x084F, .lineRight, "Line"), (0x0850, .lineLeft, "Line"),
            (0x044F, .barRight, "Word"), (0x0450, .barLeft, "Word"),
            (0x024F, .blockNarrowRight, "Char"), (0x0250, .blockNarrowLeft, "Char"),
            (0x064F, .blockWideRight, "Word"), (0x0650, .blockWideLeft, "Word"),
        ]
        for (code, icon, caption) in expected {
            #expect(legend(code) == Legend(face: .icon(icon), caption: caption), "0x\(String(code, radix: 16))")
        }
    }

    @Test func navigationChordRuleIgnoresRightHandBit() {
        #expect(legend(0x1450) == legend(0x0450))
        #expect(legend(0x1250) == legend(0x0250))
        #expect(legend(0x184F) == legend(0x084F))
        #expect(legend(0x164F) == legend(0x064F))
        #expect(legend(0x1450) == Legend(face: .icon(.barLeft), caption: "Word"))
        #expect(legend(0x0150) == Legend(face: .icon(.arrowLeft), caption: "⌃"))
        #expect(legend(0x1150) == Legend(face: .icon(.arrowLeft), caption: "R⌃"))
    }

    @Test func arrowChordMaskEdgeCases() {
        // right-hand bit alone (no modifier) is not a rule combo: unchanged hex fallback
        #expect(legend(0x1050).isFallback)
        // Cmd+Alt and Shift+Cmd are not rule combos: generic arrow face plus modifier symbols
        #expect(legend(0x0C50) == Legend(face: .icon(.arrowLeft), caption: "⌥⌘"))
        #expect(legend(0x0A50) == Legend(face: .icon(.arrowLeft), caption: "⇧⌘"))
        #expect(legend(0x124F) == legend(0x024F))
        for code: UInt16 in [0x1250, 0x124F, 0x1450, 0x144F, 0x1850, 0x184F, 0x1650, 0x164F] {
            let caption = legend(code).caption ?? ""
            #expect(!caption.hasPrefix("R"), "0x\(String(code, radix: 16))")
        }
    }

    @Test func rightHandSystemChordIsNotATableHit() {
        #expect(legend(0x182C) == Legend(face: .icon(.space), caption: "R⌘"))
    }

    @Test func f11AndSystemChordTable() {
        #expect(legend(0x0044) == Legend(face: .icon(.desktop)))
        #expect(legend(0x0806) == Legend(face: .text("C"), caption: "⌘"))
        #expect(legend(0x0804) == Legend(face: .text("A"), caption: "⌘"))
        // LCTL|LSFT(A) keeps the generic path
        #expect(legend(0x0304) == Legend(face: .text("A"), caption: "⇧⌃"))
    }

    @Test func macroKeysShowIconWithNumber() {
        #expect(legend(0x7700) == Legend(face: .icon(.macro), caption: "0"))
        #expect(legend(0x7705) == Legend(face: .icon(.macro), caption: "5"))
        #expect(legend(0x777F) == Legend(face: .icon(.macro), caption: "127"))
    }

    @Test func layerKeysCarryTargetAndOperation() {
        #expect(legend(0x5221) == Legend(face: .text(""), targetLayer: 1, layerOp: .mo))
    }

    @Test func layerOperationsAreText() {
        #expect(legend(0x5200) == Legend(face: .text("To"), targetLayer: 0, layerOp: .to))
        #expect(legend(0x5262) == Legend(face: .text("Tgl"), targetLayer: 2, layerOp: .tg))
        #expect(legend(0x5241) == Legend(face: .text("Def"), targetLayer: 1, layerOp: .df))
        #expect(legend(0x5283) == Legend(face: .text("1x"), targetLayer: 3, layerOp: .osl))
        #expect(legend(0x52C3) == Legend(face: .text("Tap"), targetLayer: 3, layerOp: .tt))
    }

    @Test func navigationAndDeleteAreText() {
        #expect(legend(0x004D) == Legend(face: .text("End")))
    }

    @Test func homeIsHouseIconAndPagingKeysAreTwoLines() {
        #expect(legend(0x004A) == Legend(face: .icon(.home)))
        #expect(legend(0x004B) == Legend(face: .text("Pg\nUp")))
        #expect(legend(0x004E) == Legend(face: .text("Pg\nDn")))
        #expect(legend(0x004C) == Legend(face: .text("Del")))
    }

    private func custom(_ names: [String]) -> [CustomKeycode] {
        names.map { CustomKeycode(name: $0, title: $0, shortName: $0) }
    }

    @Test func bluetoothProfilesHaveGlyphAndDot() throws {
        let custom = try fixtureLayout().customKeycodes
        let expected: [(UInt16, ProfileDot)] = [(0x7E00, .green), (0x7E01, .red), (0x7E02, .blue)]
        for (code, dot) in expected {
            #expect(legend(code, custom: custom) == Legend(face: .icon(.bluetooth), badge: dot), "code \(code)")
        }
    }

    @Test func cornixActionKeys() throws {
        let custom = try fixtureLayout().customKeycodes
        #expect(legend(0x7E03, custom: custom) == Legend(face: .icon(.bluetooth), caption: "→"))
        #expect(legend(0x7E04, custom: custom) == Legend(face: .icon(.bluetooth), caption: "←"))
        #expect(legend(0x7E05, custom: custom) == Legend(face: .icon(.bluetooth), caption: "✕", isDestructive: true))
        #expect(legend(0x7E06, custom: custom) == Legend(face: .text("USB\nBLE")))
        #expect(legend(0x7E07, custom: custom) == Legend(face: .text("Peer"), caption: "✕", isDestructive: true))
    }

    @Test func lookupIsByNameNotIndex() {
        let shifted = custom(["X", "Y", "BT1"])
        #expect(legend(0x7E02, custom: shifted) == Legend(face: .icon(.bluetooth), badge: .red))
        #expect(legend(0x7E00, custom: shifted) == Legend(face: .text("X")))
    }

    @Test func destructiveCornixKeysAreFlaggedByNameAtAnyIndex() {
        let shifted = custom(["X", "CLR_BT", "Y", "CLR_PEER"])
        #expect(legend(0x7E01, custom: shifted).isDestructive)
        #expect(legend(0x7E03, custom: shifted).isDestructive)
    }

    @Test func qmkDestructiveCodesShowTextFacesAndAreFlagged() {
        #expect(legend(0x7C00) == Legend(face: .text("Boot"), isDestructive: true))
        #expect(legend(0x7C03) == Legend(face: .text("EEPR"), isDestructive: true))
        #expect(!legend(0x7C00).isFallback)
        #expect(!legend(0x7C03).isFallback)
    }

    @Test func otherKeysAreNotFlagged() {
        // FOO is the custom key at index 4 (0x7E04); it is not in the table
        let keys = custom(["BT0", "BT1", "NEXT_BT", "SWITCH", "FOO"])
        let codes: [UInt16] = [0x0014, 0x7C01, 0x7E00, 0x7E01, 0x7E02, 0x7E03, 0x7E04]
        for code in codes {
            #expect(!legend(code, custom: keys).isDestructive, "code \(code)")
        }
    }

    @Test func unknownCustomNameKeepsShortName() {
        let foo = [CustomKeycode(name: "FOO", title: "Foo", shortName: "Next\nBT")]
        #expect(legend(0x7E00, custom: foo) == Legend(face: .text("Next\nBT")))
    }

    @Test func powerAndMouseKeys() {
        #expect(legend(0x00A5) == Legend(face: .icon(.power)))
        #expect(legend(0x00D3) == Legend(face: .icon(.mouse), caption: "3"))
        #expect(legend(0x00CD) == Legend(face: .icon(.mouse), caption: "↑"))
        #expect(legend(0x00DB) == Legend(face: .icon(.mouse), caption: "←"))
        #expect(legend(0x00DE) == Legend(face: .icon(.mouse), caption: "Acl1"))
    }

    @Test func mouseCaptions() {
        let captions = (1...8).map(String.init) + ["↑", "↓", "←", "→", "↑", "↓", "←", "→", "Acl0", "Acl1", "Acl2"]
        let codes: [UInt16] = Array(0xD1...0xD8) + Array(0xCD...0xD0) + Array(0xD9...0xDC) + Array(0xDD...0xDF)
        for (code, caption) in zip(codes, captions) {
            #expect(legend(code) == Legend(face: .icon(.mouse), caption: caption), "code \(code)")
            #expect(KeycodeTables.mouseCaption(code) == caption)
        }
        #expect(KeycodeTables.mouseCaption(0xCC) == nil)
        #expect(KeycodeTables.mouseCaption(0xE0) == nil)
    }

    @Test func mouseKeyUnderLayerTapKeepsLayerCaptionOnly() {
        // LT(1,KC_BTN1): the caption slot is the layer name, so the button number is dropped
        #expect(legend(0x41D1) == Legend(face: .icon(.mouse), targetLayer: 1, layerOp: .lt))
    }

    @Test func wrappedPowerAndMouseKeysAreNotHex() {
        #expect(legend(0x01A5) == Legend(face: .icon(.power), caption: "⌃"))
        // The mouse button caption is dropped on purpose.
        #expect(legend(0x01D1) == Legend(face: .icon(.mouse), caption: "⌃"))
    }

    @Test func wrapperAroundUnknownBaseKeyIsFallback() {
        #expect(legend(0x0100 | 0x00FF).isFallback)
    }

    @Test func macroKeycodeShowsMacroNumber() {
        #expect(legend(0x7703) == Legend(face: .icon(.macro), caption: "3"))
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
            (0x002A, .backspace), (0x0028, .enter), (0x002B, .tab), (0x0029, .escape),
            (0x002C, .space), (0x0052, .arrowUp), (0x0051, .arrowDown), (0x0050, .arrowLeft),
            (0x004F, .arrowRight),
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
    }

    @Test func unknownKeycodeIsFlaggedHex() {
        #expect(legend(0xFFFF) == Legend(face: .text("0xFFFF"), isFallback: true))
        #expect(legend(0x7F00) == Legend(face: .text("0x7F00"), isFallback: true))
        #expect(legend(0x5300) == Legend(face: .text("0x5300"), isFallback: true))
        #expect(legend(0x52A0) == Legend(face: .text("0x52A0"), isFallback: true))
        #expect(legend(0x52B0) == Legend(face: .text("0x52B0"), isFallback: true))
    }

    @Test func clearAndClearAgainDiffer() {
        #expect(legend(0x9C).text == "Clear")
        #expect(legend(0xA2).text == "ClrAgn")
    }

    @Test func fixtureLayerZeroPositions() throws {
        let layout = try fixtureLayout()
        func at(_ row: Int, _ col: Int) -> Legend {
            legend(layout.keymap[0][row][col], custom: layout.customKeycodes)
        }
        #expect(at(0, 1).text == "Q")
        #expect(at(3, 4) == Legend(face: .text(""), targetLayer: 1, layerOp: .mo))
        #expect(at(1, 1).text == "A")
        #expect(at(1, 2).text == "S")
    }

    @Test func fixtureCustomKeyOnLayerThree() throws {
        let layout = try fixtureLayout()
        let code = layout.keymap[3][3][2]
        #expect(code == 0x7E00)
        #expect(legend(code, custom: layout.customKeycodes) == Legend(face: .icon(.bluetooth), badge: .green))
    }
}
