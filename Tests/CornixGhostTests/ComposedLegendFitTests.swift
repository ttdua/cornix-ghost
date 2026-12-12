import AppKit
import SwiftUI
import Testing
@testable import CornixGhost

/// Width check for composed modifier legends (face + modifier caption) against the cap, at both display scales.
/// `NSFont` approximates SwiftUI's rounded font and covers width only; the PNG render is the visual confirmation.
@Suite struct ComposedLegendFitTests {
    private static let scales: [Double] = [0.6, 1.0]

    private static func layout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    private static func font(size: CGFloat) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: .medium)
        guard let rounded = base.fontDescriptor.withDesign(.rounded), let font = NSFont(descriptor: rounded, size: size) else {
            return base
        }
        return font
    }

    private static func width(_ text: String, size: CGFloat) -> CGFloat {
        NSAttributedString(string: text, attributes: [.font: font(size: size)]).size().width
    }

    /// Distinct modified codes used on any layer whose legend is not the hex fallback: composed legends
    /// (with a caption) and lone-Shift symbol faces (without one).
    private static func modifiedCodes(_ layout: VialLayout) -> [UInt16] {
        let used = layout.keymap.flatMap { $0.flatMap { $0 } }
        let modified = Set(used.filter { (0x0100...0x1FFF).contains($0) })
        return modified.sorted().filter { !KeycodeLegends.legend(for: $0, custom: layout.customKeycodes).isFallback }
    }

    private static func composedCodes(_ layout: VialLayout) -> [UInt16] {
        modifiedCodes(layout).filter { KeycodeLegends.legend(for: $0, custom: layout.customKeycodes).caption != nil }
    }

    @Test func composedLegendsFitTheCap() throws {
        let layout = try Self.layout()
        let fixtureCodes = Self.composedCodes(layout)
        // Measured: the fixture yields exactly 11 composed codes.
        #expect(fixtureCodes.count == 11, "fixture yields \(fixtureCodes.count) composed codes")
        let allCodes = Self.modifiedCodes(layout) + [0x1F04, 0x0E04]
        for code in allCodes {
            let legend = KeycodeLegends.legend(for: code, custom: layout.customKeycodes)
            #expect(!legend.isFallback, "code \(String(code, radix: 16))")
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let limit = unit * 0.92 - unit * 0.1
                switch legend.face {
                case .text(let text):
                    for line in text.split(separator: "\n") {
                        let w = Self.width(String(line), size: unit * 0.26)
                        #expect(w <= limit, "face \(text) code \(String(code, radix: 16)) scale \(scale): \(w) > \(limit)")
                    }
                case .icon(let icon):
                    // Drawn icons (Bluetooth, cursor arrows) have no symbol name; every other icon must resolve to a real SF Symbol.
                    if let name = KeyIconSymbol.name(for: icon) {
                        #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "symbol \(name)")
                    } else {
                        #expect(icon == .bluetooth || icon.cursorArrow != nil)
                    }
                }
                if let caption = legend.caption {
                    let w = Self.width(caption, size: unit * 0.15)
                    #expect(w <= limit, "caption \(caption) code \(String(code, radix: 16)) scale \(scale): \(w) > \(limit)")
                }
            }
        }
    }

    /// Icon-first captions and the two-line paging faces, fitted as the key draws them (1u key).
    @Test func iconFirstLegendsAreWholeAtBothScales() {
        let cases: [(UInt16, String?, [String])] = [
            (0x024F, "Char", []), (0x044F, "Word", []), (0x064F, "Word", []), (0x084F, "Line", []),
            (0x0A21, "Crop", []), (0x0A22, "Shot", []),
            (0x004B, nil, ["Pg", "Up"]), (0x004E, nil, ["Pg", "Dn"])
        ]
        let unitKey = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        for (code, caption, lines) in cases {
            let legend = KeycodeLegends.legend(for: code, custom: [])
            #expect(!legend.isFallback, "code \(String(code, radix: 16))")
            #expect(legend.caption == caption)
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let resolved = ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil,
                                           ownLayer: nil, isFallback: false, badge: nil)
                let fits = KeyView.legendFits(for: resolved, key: unitKey, unit: unit)
                #expect(fits.face.count == lines.count)
                var results = fits.face
                if let fit = fits.caption { results.append(fit) }
                #expect(results.count == lines.count + (caption == nil ? 0 : 1))
                for fit in results {
                    #expect(fit.size >= 6 && !fit.truncated, "code \(String(code, radix: 16)) scale \(scale): \(fit)")
                }
            }
        }
    }

    /// No resolved fixture key on any layer is a hex fallback.
    @Test func fixtureHasNoFallbackKeys() throws {
        let layout = try Self.layout()
        let keys = try KLEGeometry.keys(fromKLE: layout.kle)
        for layer in 0..<layout.layerCount {
            for key in keys {
                let resolved = LayerResolver.resolve(layout: layout, layer: layer, row: key.row, col: key.col) { "L\($0)" }
                #expect(!resolved.isFallback, "layer \(layer) \(key.row),\(key.col)")
            }
        }
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpComposedLayers` writes PNGs to /tmp/composed-legends.
    /// Layer indices are the app's: 0 is the base layer, so 2 and 4 are the third and fifth layers.
    @MainActor @Test func dumpComposedLayers() throws {
        guard ProcessInfo.processInfo.environment["CORNIX_DUMP_KEYS"] != nil else { return }
        let layout = try Self.layout()
        let keys = try KLEGeometry.keys(fromKLE: layout.kle)
        let bounds = KeyBounds(keys: keys)
        let origin = CGPoint(x: bounds.minX, y: bounds.minY)
        let folder = URL(fileURLWithPath: "/tmp/composed-legends", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let layers = ProcessInfo.processInfo.environment["CORNIX_DUMP_LAYERS"] == "all" ? Array(0..<layout.layerCount) : [2, 4]
        for layer in layers {
            let resolved = keys.map { LayerResolver.resolve(layout: layout, layer: layer, row: $0.row, col: $0.col) { "L\($0)" } }
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let board = ZStack(alignment: .topLeading) {
                    ForEach(keys.indices, id: \.self) { KeyView(key: keys[$0], resolved: resolved[$0], unit: unit, origin: origin) }
                }
                .frame(width: bounds.width * unit, height: bounds.height * unit, alignment: .topLeading)
                .padding(12)
                .background(Color(white: 0.2))
                let renderer = ImageRenderer(content: board)
                renderer.scale = 4
                guard let tiff = renderer.nsImage?.tiffRepresentation,
                      let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                    Issue.record("render failed layer \(layer) scale \(scale)")
                    continue
                }
                try png.write(to: folder.appendingPathComponent("layer\(layer)-\(scale).png"))
            }
        }
    }
}
