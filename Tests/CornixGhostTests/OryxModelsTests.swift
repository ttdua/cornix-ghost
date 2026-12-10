import XCTest
@testable import CornixGhost

final class OryxModelsTests: XCTestCase {
    func testMalformedFieldsAreDroppedNotFatal() throws {
        let layout: OryxLayout = try decode("""
        {"hashId": "Pm0KL", "title": "Mine", "geometry": "voyager", "revision": {
          "hashId": "or7RDr", "title": null,
          "layers": [
            {"title": "Sym", "position": 1, "keys": [null, {"tap": {"code": "KC_A"}}]},
            {"position": 0, "color": "#ff0000", "keys": [
              {"tap": {"code": "KC_Q", "layer": "oops"}, "hold": {"code": "MO", "layer": 1}, "customLabel": 5}
            ]}
          ],
          "combos": [
            null,
            {"keyIndices": [1, 2], "layerIdx": 0, "name": "Esc", "trigger": {"code": "KC_ESCAPE"}},
            {"keyIndices": [3]},
            {"keyIndices": "bad"}
          ]
        }}
        """)
        let layers = layout.revision.sortedLayers
        XCTAssertEqual(layers.map(\.title), ["Layer 0", "Sym"], "sorted by position; a missing title gets a name")
        XCTAssertNil(layout.revision.title)

        let base = try XCTUnwrap(layers[0].key(at: 0))
        XCTAssertEqual(base.tap?.code, "KC_Q")
        XCTAssertNil(base.tap?.layer, "a layer of the wrong type is dropped")
        XCTAssertEqual(base.hold?.layer, 1)
        XCTAssertNil(base.customLabel)
        XCTAssertEqual(layers[0].color, "#ff0000")
        XCTAssertNil(layers[0].key(at: 1), "past the end")

        XCTAssertEqual(layers[1].keys.count, 2, "a null key keeps its place")
        XCTAssertEqual(layers[1].keys[0], OryxKey())
        XCTAssertEqual(layers[1].keys[1].tap?.code, "KC_A")

        // Only combos of two or more keys survive.
        XCTAssertEqual(layout.revision.combos?.map(\.name), ["Esc"])
        XCTAssertEqual(layout.revision.combos?.first?.keyIndices, [1, 2])
    }

    func testARevisionNeedsItsIdAndLayers() {
        XCTAssertThrowsError(try decode(OryxRevision.self, #"{"layers": []}"#))
        XCTAssertThrowsError(try decode(OryxRevision.self, #"{"hashId": "abc"}"#))
        XCTAssertNoThrow(try decode(OryxRevision.self, #"{"hashId": "abc", "layers": []}"#))
    }

    func testRealLayoutDecodesAndSurvivesTheCache() throws {
        let layout = try Fixture.voyagerLayout()
        XCTAssertEqual(layout.hashId, "Pm0KL")
        XCTAssertEqual(layout.revision.hashId, "or7RDr")
        XCTAssertEqual(layout.revision.sortedLayers.map(\.title), ["Main", "Sym+Num", "Brd+Sys", "Mouse"])
        let geometry = try XCTUnwrap(KeyboardGeometry.matching(layout.geometry))
        for layer in layout.revision.layers {
            XCTAssertEqual(layer.keys.count, geometry.keyCount, layer.title)
        }
        // The cache is the layout encoded and decoded again (LayoutStore.writeCache / readCache).
        let cached = try JSONDecoder().decode(OryxLayout.self, from: JSONEncoder().encode(layout))
        XCTAssertEqual(cached, layout)
    }

    func testModifierSymbolsAreInMacOrder() {
        XCTAssertEqual(OryxModifiers().symbols, "")
        XCTAssertEqual(OryxModifiers(leftCtrl: true, rightShift: true).symbols, "⌃⇧")
        XCTAssertEqual(OryxModifiers(leftShift: true, leftAlt: true, rightCtrl: true, rightGui: true).symbols, "⌃⌥⇧⌘")
        XCTAssertEqual(OryxModifiers(leftGui: false, rightGui: true).symbols, "⌘")
    }
}

final class LayoutRefTests: XCTestCase {
    func testSerialNumberOfOryxFirmware() {
        let ref = LayoutRef(serial: "Pm0KL/or7RDr", geometry: "voyager")
        XCTAssertEqual(ref?.hashId, "Pm0KL")
        XCTAssertEqual(ref?.revisionId, "or7RDr")
        XCTAssertEqual(ref?.isLatest, false)
        XCTAssertEqual(ref?.storageString, "voyager:Pm0KL/or7RDr")
        for serial in ["", "Pm0KL", "a/b/c", "Pm 0KL/x", "/or7RDr", "Pm0KL/../x", String(repeating: "a", count: 33) + "/b"] {
            XCTAssertNil(LayoutRef(serial: serial), serial)
        }
    }

    func testUserInput() {
        let link = LayoutRef(userInput: "  https://configure.zsa.io/voyager/layouts/Pm0KL/latest/0\n")
        XCTAssertEqual(link?.description, "Pm0KL/latest")
        XCTAssertEqual(link?.geometry, "voyager")
        XCTAssertEqual(link?.isLatest, true)

        let pinned = LayoutRef(userInput: "https://configure.zsa.io/moonlander/layouts/abc12/XyZ9/2")
        XCTAssertEqual(pinned?.description, "abc12/XyZ9")
        XCTAssertEqual(pinned?.geometry, "moonlander")

        XCTAssertEqual(LayoutRef(userInput: "Pm0KL")?.description, "Pm0KL/latest")
        XCTAssertNil(LayoutRef(userInput: "Pm0KL")?.geometry)
        XCTAssertEqual(LayoutRef(userInput: "Pm0KL/or7RDr")?.description, "Pm0KL/or7RDr")

        for junk in ["", "   ", "not a layout!", "a/b/c", "https://example.com/voyager/layouts/Pm0KL",
                     "https://configure.zsa.io/voyager", String(repeating: "a", count: 33)] {
            XCTAssertNil(LayoutRef(userInput: junk), junk)
        }
    }

    func testStoredFormComesBackTheSame() {
        for ref in [LayoutRef(hashId: "Pm0KL"), LayoutRef(hashId: "Pm0KL", revisionId: "or7RDr", geometry: "voyager")] {
            let back = LayoutRef(userInput: ref.storageString)
            XCTAssertEqual(back, ref)
            XCTAssertEqual(back?.geometry, ref.geometry)
        }
    }

    func testTheSameLayoutOnAnotherGeometryIsTheSameLayout() {
        let a = LayoutRef(hashId: "Pm0KL", geometry: "voyager")
        let b = LayoutRef(hashId: "Pm0KL")
        XCTAssertEqual(a, b)
        XCTAssertEqual(Set([a, b]).count, 1)
        XCTAssertNotEqual(a, LayoutRef(hashId: "Pm0KL", revisionId: "or7RDr"))
    }
}
