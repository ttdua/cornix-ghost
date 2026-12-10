import XCTest
@testable import CornixGhost

final class KeyLabelsTests: XCTestCase {
    /// Base, "Nav" (no color of its own) and "Fn" (its own color).
    private func layers() throws -> [OryxLayer] {
        try decode("""
        [
          {"title": "Base", "position": 0, "keys": [{"tap": {"code": "KC_Q"}}]},
          {"title": "Nav", "position": 1, "color": "", "keys": [{"tap": {"code": "KC_TRANSPARENT"}}, {"tap": {"code": "KC_TRNS"}}]},
          {"title": "Fn", "position": 2, "color": "#123456", "keys": []}
        ]
        """)
    }

    private func legend(_ json: String) throws -> KeyLegend {
        try KeyLabels.legend(for: decode(OryxKey.self, json), layers: layers())
    }

    func testKeycodeNames() {
        let expected = [
            "KC_A": "A", "KC_1": "1", "KC_F12": "F12", "KC_ENTER": "⏎", "KC_ENT": "⏎", "KC_KP_7": "kp7",
            "KC_NO": "", "QK_BOOT": "Boot", "DRAG_SCROLL": "Scroll",
            // Unknown codes: the prefix goes, words are capitalized, long ones are cut.
            "KC_PAUSE": "Pause", "KC_FN": "Fn", "KC_SYSTEM_SLEEP": "System S…", "SOMETHING": "Something",
        ]
        for (code, label) in expected {
            XCTAssertEqual(KeyLabels.label(for: code), label, code)
        }
    }

    func testTapAndHold() throws {
        let key = try legend(#"{"tap": {"code": "KC_A"}, "hold": {"code": "MO", "layer": 1}}"#)
        XCTAssertEqual(key.main, "A")
        XCTAssertEqual(key.sub, "Nav")
        XCTAssertEqual(key.subColorHex, LayerPalette.colors[1])
        XCTAssertNil(key.mainColorHex)
        XCTAssertFalse(key.isEmpty)
    }

    func testAHoldOnlyKeyShowsTheHoldAsItsLegend() throws {
        let key = try legend(#"{"hold": {"code": "KC_LEFT_SHIFT"}}"#)
        XCTAssertEqual(key.main, "⇧")
        XCTAssertNil(key.sub)
        XCTAssertFalse(key.isEmpty)
    }

    func testDoubleTapShowsWhenThereIsNoHold() throws {
        XCTAssertEqual(try legend(#"{"tap": {"code": "KC_A"}, "doubleTap": {"code": "KC_B"}}"#).sub, "2× B")
        let both = try legend(#"{"tap": {"code": "KC_A"}, "hold": {"code": "KC_C"}, "doubleTap": {"code": "KC_B"}}"#)
        XCTAssertEqual(both.sub, "C")
    }

    func testEmojiThenCustomLabelThenTap() throws {
        XCTAssertEqual(try legend(#"{"emoji": "🚀", "customLabel": "X", "tap": {"code": "KC_A"}}"#).main, "🚀")
        XCTAssertEqual(try legend(#"{"emoji": "", "customLabel": "Copy", "tap": {"code": "KC_A"}}"#).main, "Copy")
        XCTAssertEqual(try legend(#"{"customLabel": "", "tap": {"code": "KC_A"}}"#).main, "A")
    }

    func testModifiersComeBeforeTheKey() throws {
        XCTAssertEqual(try legend(#"{"tap": {"code": "KC_C", "modifiers": {"leftGui": true}}}"#).main, "⌘C")
    }

    func testEmptyKeys() throws {
        XCTAssertTrue(try legend("{}").isEmpty)
        XCTAssertTrue(try legend(#"{"tap": {"code": "KC_NO"}}"#).isEmpty)
        XCTAssertTrue(try legend(#"{"tap": {"code": ""}}"#).isEmpty)
    }

    func testLayerKeysTakeTheNameAndColorOfTheirLayer() throws {
        let toggle = try legend(#"{"tap": {"code": "TG", "layer": 2}}"#)
        XCTAssertEqual(toggle.main, "⇄Fn")
        XCTAssertEqual(toggle.mainColorHex, "#123456")

        let to = try legend(#"{"tap": {"code": "TO", "layer": 1}}"#)
        XCTAssertEqual(to.main, "→Nav")
        XCTAssertEqual(to.mainColorHex, LayerPalette.colors[1], "an empty layer color means the palette")

        let unknown = try legend(#"{"tap": {"code": "OSL", "layer": 6}}"#)
        XCTAssertEqual(unknown.main, "1×L6")
        XCTAssertEqual(unknown.mainColorHex, LayerPalette.colors[6])
    }

    func testRGBKeyShowsItsColor() throws {
        let key = try legend(##"{"tap": {"code": "RGB", "color": "#00ff00"}}"##)
        XCTAssertEqual(key.main, "●")
        XCTAssertEqual(key.mainColorHex, "#00ff00")
    }

    func testTransparentKeysBorrowFromTheBaseLayer() throws {
        let layers = try layers()
        let borrowed = KeyLabels.legend(forKeyAt: 0, layer: 1, in: layers)
        XCTAssertEqual(borrowed.main, "Q")
        XCTAssertTrue(borrowed.isTransparent)

        // Nothing underneath on the base layer: the key shows as transparent itself.
        let alone = KeyLabels.legend(forKeyAt: 1, layer: 1, in: layers)
        XCTAssertEqual(alone.main, "▽")
        XCTAssertFalse(alone.isTransparent)

        let own = KeyLabels.legend(forKeyAt: 0, layer: 0, in: layers)
        XCTAssertEqual(own.main, "Q")
        XCTAssertFalse(own.isTransparent)

        XCTAssertTrue(KeyLabels.legend(forKeyAt: 5, layer: 1, in: layers).isEmpty, "no such key")
        XCTAssertTrue(KeyLabels.legend(forKeyAt: 0, layer: 9, in: layers).isEmpty, "no such layer")
    }

    func testAKeyWithAHoldIsNotTransparent() throws {
        XCTAssertTrue(KeyLabels.isTransparent(try decode(#"{"tap": {"code": "KC_TRANSPARENT"}}"#)))
        XCTAssertFalse(KeyLabels.isTransparent(try decode(#"{"tap": {"code": "KC_TRANSPARENT"}, "hold": {"code": "KC_LCTL"}}"#)))
        XCTAssertFalse(KeyLabels.isTransparent(try decode(#"{"tap": {"code": "KC_A"}}"#)))
        XCTAssertFalse(KeyLabels.isTransparent(try decode("{}")))
    }

    func testMacros() throws {
        // Oryx puts a macro on a KC_TRANSPARENT action; it is still a key of its own.
        let named = #"{"tap": {"code": "KC_TRANSPARENT", "macro": {"name": " Sign ", "keys": []}}}"#
        XCTAssertFalse(KeyLabels.isTransparent(try decode(named)))
        XCTAssertEqual(try legend(named).main, "Sign")

        func label(_ keys: String) throws -> String {
            KeyLabels.macroLabel(try decode(OryxMacro.self, #"{"keys": \#(keys)}"#))
        }
        XCTAssertEqual(try label(#"[{"code": "KC_H"}, {"code": "KC_I", "modifiers": {"leftShift": true}}, {"code": "KC_TRANSPARENT"}]"#), "H ⇧I")
        XCTAssertEqual(try label(#"[{"code": "KC_A"}, {"code": "KC_B"}, {"code": "KC_C"}, {"code": "KC_D"}, {"code": "KC_E"}, {"code": "KC_F"}]"#), "A B C D …")
        XCTAssertEqual(try label(#"[{"code": "KC_TRANSPARENT"}, null, {}]"#), "Macro")
    }

    func testPaletteWrapsAround() throws {
        let layers = try layers()
        XCTAssertEqual(LayerPalette.hex(for: 2, in: layers), "#123456")
        XCTAssertEqual(LayerPalette.hex(for: LayerPalette.colors.count, in: layers), LayerPalette.colors[0])
        XCTAssertEqual(LayerPalette.hex(for: -1, in: layers), LayerPalette.colors.last)
    }

    func testRealLayout() throws {
        let layers = try Fixture.voyagerLayout().revision.layers
        func legend(_ index: Int, _ layer: Int) -> KeyLegend { KeyLabels.legend(forKeyAt: index, layer: layer, in: layers) }
        XCTAssertEqual(legend(0, 0).main, "=")
        XCTAssertEqual(legend(0, 0).sub, "Esc")
        XCTAssertEqual(legend(6, 0).main, "⇥")
        XCTAssertEqual(legend(6, 0).sub, "Mouse")
        XCTAssertEqual(legend(6, 0).subColorHex, LayerPalette.colors[3])
        XCTAssertEqual(legend(7, 0).main, "Q")
        XCTAssertEqual(legend(0, 1).main, "Esc")
        XCTAssertEqual(legend(1, 1).main, "F1")
        // Every key of every layer gets a legend, and only upper layers borrow from the base.
        for layer in layers {
            for index in layer.keys.indices {
                let legend = legend(index, layer.position)
                XCTAssertFalse(legend.isTransparent && layer.position == 0, "\(layer.title) key \(index)")
                XCTAssertFalse(legend.isEmpty && !legend.main.isEmpty, "\(layer.title) key \(index)")
            }
        }
    }
}
