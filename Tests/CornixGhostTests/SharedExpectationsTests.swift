import XCTest
@testable import CornixGhost

/// The expectations in `shared/` at the top of the repository, which the tests of the Linux and
/// Windows version (`cross/crates/core/tests/shared.rs`) check too. The two apps share no code,
/// so this is what keeps them drawing the same keyboard: when a file in `shared/` changes, both
/// must follow.
final class SharedExpectationsTests: XCTestCase {
    private typealias JSON = [String: Any]

    private func shared(_ name: String) throws -> JSON {
        let url = Fixture.root.appendingPathComponent("shared/\(name).json")
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? JSON, "shared/\(name).json")
    }

    /// A text of the shared files as the Mac writes it: `$GUI+C` is `⌘C`.
    private func local(_ text: String) throws -> String {
        let names = try XCTUnwrap(shared("platforms")["macos"] as? [String: String])
        // The longest names first, so `$CTRL+` isn't taken for `$CTRL`.
        return names.sorted { $0.key.count > $1.key.count }
            .reduce(text) { $0.replacingOccurrences(of: $1.key, with: $1.value) }
    }

    private func optional(_ value: Any?) throws -> String? {
        try (value as? String).map(local)
    }

    /// A part of a shared file as one of the app's models.
    private func model<T: Decodable>(_ type: T.Type = T.self, from value: Any?) throws -> T {
        let data = try JSONSerialization.data(withJSONObject: XCTUnwrap(value), options: [.fragmentsAllowed])
        return try JSONDecoder().decode(type, from: data)
    }

    private func number(_ value: Any?) throws -> Double {
        try XCTUnwrap(value as? NSNumber).doubleValue
    }

    private func expectedLegend(_ value: Any?) throws -> KeyLegend {
        let legend = try XCTUnwrap(value as? JSON)
        return KeyLegend(
            main: try local(XCTUnwrap(legend["main"] as? String)),
            sub: try optional(legend["sub"]),
            mainColorHex: try optional(legend["mainColor"]),
            subColorHex: try optional(legend["subColor"]),
            isTransparent: try XCTUnwrap(legend["transparent"] as? Bool),
            isEmpty: try XCTUnwrap(legend["empty"] as? Bool)
        )
    }

    func testPlacement() throws {
        let placement = try shared("placement")
        XCTAssertEqual(ScreenAnchor.allCases.map(\.rawValue), placement["anchors"] as? [String])
        func numbers(_ value: Any?) throws -> [Double] {
            try XCTUnwrap(value as? [NSNumber]).map(\.doubleValue)
        }
        for item in try XCTUnwrap(placement["origins"] as? [JSON]) {
            let anchor = try XCTUnwrap(ScreenAnchor(rawValue: XCTUnwrap(item["anchor"] as? String)))
            let margins = try numbers(item["margins"]), area = try numbers(item["area"])
            let size = try numbers(item["size"]), origin = try numbers(item["origin"])
            let placed = Placement(anchor: anchor, marginX: margins[0], marginY: margins[1])
                .origin(in: CGRect(x: area[0], y: area[1], width: area[2], height: area[3]), size: CGSize(width: size[0], height: size[1]))
            XCTAssertEqual([Double(placed.x), Double(placed.y)], origin, "\(item)")
        }
    }

    func testKeycodeNames() throws {
        let keycodes = try shared("keycodes")
        for group in ["names", "derived"] {
            let labels = try XCTUnwrap(keycodes[group] as? [String: String])
            XCTAssertFalse(labels.isEmpty, group)
            for (code, label) in labels {
                XCTAssertEqual(KeyLabels.label(for: code), try local(label), code)
            }
        }
    }

    func testLegends() throws {
        let legends = try shared("legends")
        let layers: [OryxLayer] = try model(from: legends["layers"])
        for item in try XCTUnwrap(legends["keys"] as? [JSON]) {
            let key: OryxKey = try model(from: item["key"])
            XCTAssertEqual(KeyLabels.legend(for: key, layers: layers), try expectedLegend(item["legend"]), "\(item["name"] ?? "")")
        }
        for item in try XCTUnwrap(legends["positions"] as? [JSON]) {
            let index = try XCTUnwrap(item["index"] as? Int), layer = try XCTUnwrap(item["layer"] as? Int)
            let legend = KeyLabels.legend(forKeyAt: index, layer: layer, in: layers)
            XCTAssertEqual(legend, try expectedLegend(item["legend"]), "\(item["name"] ?? "")")
        }
    }

    func testLayerColors() throws {
        let legends = try shared("legends")
        let layers: [OryxLayer] = try model(from: legends["layers"])
        let colors = try XCTUnwrap(legends["layerColors"] as? JSON)
        XCTAssertEqual(LayerPalette.colors, colors["palette"] as? [String])
        for item in try XCTUnwrap(colors["cases"] as? [[Any]]) {
            let position = try XCTUnwrap(item[0] as? Int)
            XCTAssertEqual(LayerPalette.hex(for: position, in: layers), item[1] as? String, "layer \(position)")
        }
    }

    func testLegendsOfARealLayout() throws {
        let expected = try XCTUnwrap(shared("legends")["layout"] as? JSON)
        let fixture = Fixture.root.appendingPathComponent(try XCTUnwrap(expected["fixture"] as? String))
        let layout = try JSONDecoder().decode(OryxLayout.self, from: Data(contentsOf: fixture))
        let layers = layout.revision.sortedLayers
        let expectedLayers = try XCTUnwrap(expected["layers"] as? [JSON])
        XCTAssertEqual(layers.count, expectedLayers.count)
        for (layer, expected) in zip(layers, expectedLayers) {
            XCTAssertEqual(layer.position, expected["position"] as? Int)
            XCTAssertEqual(layer.title, expected["title"] as? String)
            let keys = try XCTUnwrap(expected["legends"] as? [[Any]])
            let transparent = try XCTUnwrap(expected["transparent"] as? [Int])
            let empty = try XCTUnwrap(expected["empty"] as? [Int])
            XCTAssertEqual(layer.keys.count, keys.count, layer.title)
            for (index, key) in keys.enumerated() {
                let wanted = KeyLegend(
                    main: try local(XCTUnwrap(key[0] as? String)),
                    sub: try optional(key[1]),
                    mainColorHex: try optional(key[2]),
                    subColorHex: try optional(key[3]),
                    isTransparent: transparent.contains(index),
                    isEmpty: empty.contains(index)
                )
                let legend = KeyLabels.legend(forKeyAt: index, layer: layer.position, in: layers)
                XCTAssertEqual(legend, wanted, "\(layer.title) key \(index)")
            }
        }
    }

    func testGeometry() throws {
        let geometry = try shared("geometry")
        let boards = try XCTUnwrap(geometry["boards"] as? [JSON])
        XCTAssertEqual(boards.compactMap { $0["id"] as? String }, KeyboardGeometry.all.map(\.id), "a new board needs a geometry in both apps")
        for board in boards {
            let id = try XCTUnwrap(board["id"] as? String)
            let g = try XCTUnwrap(KeyboardGeometry.matching(id), id)
            XCTAssertEqual(g.id, id)
            XCTAssertEqual(g.name, board["name"] as? String)
            XCTAssertEqual(g.keyCount, board["keyCount"] as? Int, id)
            XCTAssertEqual(g.rightHalfStart, board["rightHalfStart"] as? Int, id)
            XCTAssertEqual(Double(g.width), try number(board["width"]), accuracy: 0.001, id)
            XCTAssertEqual(Double(g.height), try number(board["height"]), accuracy: 0.001, id)

            func same(_ rect: CGRect, _ values: [Any], _ what: String) throws {
                let mine = [rect.minX, rect.minY, rect.width, rect.height].map { Double($0) }
                for (a, b) in zip(mine, values) {
                    XCTAssertEqual(a, try number(b), accuracy: 0.001, "\(id) \(what): \(rect)")
                }
            }
            func same(_ point: CGPoint, _ value: Any?, _ what: String) throws {
                let values = try XCTUnwrap(value as? [Any])
                XCTAssertEqual(Double(point.x), try number(values[0]), accuracy: 0.001, "\(id) \(what)")
                XCTAssertEqual(Double(point.y), try number(values[1]), accuracy: 0.001, "\(id) \(what)")
            }
            try same(g.centerGap, XCTUnwrap(board["centerGap"] as? [Any]), "gap")
            let navigator = try XCTUnwrap(board["navigator"] as? JSON)
            try same(g.trackballLeft, navigator["left"], "navigator left")
            try same(g.trackballRight, navigator["right"], "navigator right")
            try same(g.trackballMiddle, navigator["middle"], "navigator middle")
            XCTAssertEqual(Double(g.trackballRadius), try number(navigator["radius"]), accuracy: 0.001, id)

            let keys = try XCTUnwrap(board["keys"] as? [[Any]])
            XCTAssertEqual(g.keys.count, keys.count, id)
            for (key, expected) in zip(g.keys, keys) {
                XCTAssertEqual([key.index, key.row, key.col], expected.prefix(3).compactMap { $0 as? Int }, id)
                try same(g.frame(key), Array(expected.dropFirst(3)), "key \(key.index)")
                XCTAssertEqual(g.index(row: key.row, col: key.col), key.index, id)
            }
        }
        for item in try XCTUnwrap(geometry["matching"] as? [[Any]]) {
            let name = try XCTUnwrap(item[0] as? String)
            XCTAssertEqual(KeyboardGeometry.matching(name)?.id, item[1] as? String, name)
        }
    }

    private func describe(_ layout: LayoutRef?) -> [String?]? {
        layout.map { [$0.hashId, $0.revisionId, $0.geometry] }
    }

    private func expectedRef(_ value: Any?) -> [String?]? {
        (value as? JSON).map { [$0["layout"] as? String, $0["revision"] as? String, $0["geometry"] as? String] }
    }

    func testLayoutRefs() throws {
        let refs = try shared("layout-refs")
        for item in try XCTUnwrap(refs["userInput"] as? [JSON]) {
            let input = try XCTUnwrap(item["input"] as? String)
            XCTAssertEqual(describe(LayoutRef(userInput: input)), expectedRef(item["ref"]), "\"\(input)\"")
        }
        for item in try XCTUnwrap(refs["serial"] as? [JSON]) {
            let input = try XCTUnwrap(item["input"] as? String)
            XCTAssertEqual(describe(LayoutRef(serial: input)), expectedRef(item["ref"]), "serial \"\(input)\"")
        }
        for item in try XCTUnwrap(refs["stored"] as? [JSON]) {
            let ref = try XCTUnwrap(expectedRef(item["ref"]))
            let layout = LayoutRef(hashId: try XCTUnwrap(ref[0]), revisionId: try XCTUnwrap(ref[1]), geometry: ref[2])
            XCTAssertEqual(layout.storageString, item["text"] as? String)
            XCTAssertEqual(describe(LayoutRef(userInput: layout.storageString)), ref)
        }
    }
}
