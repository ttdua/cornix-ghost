import AppKit
import SwiftUI
import Testing
@testable import CornixGhost

@Suite struct KeyRenderTests {
    private static let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)

    private static func resolved(badge: ProfileDot?) -> ResolvedKey {
        ResolvedKey(face: .icon(.bluetooth), caption: nil, dimmed: false, tintLayer: nil, ownLayer: 3,
                    isFallback: false, badge: badge)
    }

    @Test func badgeChangeRedrawsKey() {
        func view(_ badge: ProfileDot?) -> KeyView { KeyView(key: Self.key, resolved: Self.resolved(badge: badge), unit: 34) }
        #expect(view(.green) != view(.red))
        #expect(view(.green) != view(nil))
        #expect(view(.blue) == view(.blue))
    }

    @Test func profileColourReplacesLayerTint() {
        func key(badge: ProfileDot?, tintLayer: Int?, ownLayer: Int?, dimmed: Bool = false) -> ResolvedKey {
            ResolvedKey(face: .icon(.bluetooth), caption: nil, dimmed: dimmed, tintLayer: tintLayer, ownLayer: ownLayer,
                        isFallback: false, badge: badge)
        }
        #expect(KeyView.capTint(for: key(badge: .red, tintLayer: nil, ownLayer: 3)) == KeyView.color(for: .red))
        #expect(KeyView.capTint(for: key(badge: .red, tintLayer: nil, ownLayer: nil)) == KeyView.color(for: .red))
        #expect(KeyView.capTint(for: key(badge: .blue, tintLayer: 2, ownLayer: nil)) == KeyView.color(for: .blue))
        #expect(KeyView.capTint(for: key(badge: nil, tintLayer: nil, ownLayer: 3)) == LayerPalette.color(for: 3))
        #expect(KeyView.capTint(for: key(badge: nil, tintLayer: nil, ownLayer: nil)) == nil)
        // A key that falls through from a lower layer is dimmed and untinted, badge or not.
        #expect(KeyView.capTint(for: key(badge: .green, tintLayer: nil, ownLayer: nil, dimmed: true)) == nil)
    }

    private static func destructive(dimmed: Bool = false, tintLayer: Int? = nil, ownLayer: Int? = nil) -> ResolvedKey {
        ResolvedKey(face: .text("Boot"), caption: nil, dimmed: dimmed, tintLayer: tintLayer, ownLayer: ownLayer,
                    isFallback: false, badge: nil, isDestructive: true)
    }

    private static func plain(dimmed: Bool = false, tintLayer: Int? = nil, ownLayer: Int? = nil) -> ResolvedKey {
        ResolvedKey(face: .text("Q"), caption: nil, dimmed: dimmed, tintLayer: tintLayer, ownLayer: ownLayer,
                    isFallback: false, badge: nil)
    }

    /// sRGB components [r, g, b, a], so colours compare by value rather than `Color ==`.
    private static func rgba(_ color: Color) -> [CGFloat] {
        let c = NSColor(color).usingColorSpace(.sRGB)!
        return [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent]
    }

    private static func expectSame(_ a: Color, _ b: Color, sourceLocation: SourceLocation = #_sourceLocation) {
        let (x, y) = (rgba(a), rgba(b))
        for i in 0..<4 {
            #expect(abs(x[i] - y[i]) <= 0.001, sourceLocation: sourceLocation)
        }
    }

    /// Largest per-channel difference between two colours.
    private static func distance(_ a: Color, _ b: Color) -> CGFloat {
        let (x, y) = (rgba(a), rgba(b))
        return (0..<3).map { abs(x[$0] - y[$0]) }.max() ?? 0
    }

    @Test func destructiveBorderIsTwoPointRed() {
        #expect(KeyView.borderWidth(for: Self.destructive()) == 2)
        #expect(KeyView.borderWidth(for: Self.plain()) == 1)
        Self.expectSame(KeyView.borderColor(for: Self.destructive()), KeyView.destructiveRed)
        Self.expectSame(KeyView.borderColor(for: Self.destructive(dimmed: true)), KeyView.destructiveRed)
        #expect(Self.rgba(KeyView.borderColor(for: Self.destructive(dimmed: true)))[3] == 1)
    }

    @Test func ordinaryBordersKeepTheirValues() {
        let tinted = Self.plain(tintLayer: 3)
        let tintColour = KeyView.capTint(for: tinted)!.opacity(0.85)
        Self.expectSame(KeyView.borderColor(for: tinted), tintColour)
        Self.expectSame(KeyView.borderColor(for: Self.plain()), Color.white.opacity(0.18))
        Self.expectSame(KeyView.borderColor(for: Self.plain(dimmed: true)), Color.white.opacity(0.08))
    }

    @Test func destructiveRedIsOutsideThePalettes() {
        for layer in 0...9 {
            #expect(Self.distance(KeyView.destructiveRed, LayerPalette.color(for: layer)) >= 0.15)
        }
        for dot in [ProfileDot.green, .red, .blue] {
            #expect(Self.distance(KeyView.destructiveRed, KeyView.color(for: dot)) >= 0.15)
        }
    }

    @Test func destructiveFlagTakesPartInViewEquality() {
        func view(_ destructive: Bool) -> KeyView {
            let resolved = ResolvedKey(face: .text("Boot"), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil,
                                       isFallback: false, badge: nil, isDestructive: destructive)
            return KeyView(key: Self.key, resolved: resolved, unit: 34)
        }
        #expect(view(true) != view(false))
    }

    @Test func fixtureLegibility() throws {
        let layout = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
        let keys = try KLEGeometry.keys(fromKLE: layout.kle)
        var checked = 0
        var truncated: [Double: Set<String>] = [0.6: [], 1.0: []]
        for layer in 0..<layout.layerCount {
            for key in keys {
                let resolved = LayerResolver.resolve(layout: layout, layer: layer, row: key.row, col: key.col) { "L\($0)" }
                for scale in [0.6, 1.0] {
                    let unit = CGFloat((34 * scale).rounded())
                    let fits = KeyView.legendFits(for: resolved, key: key, unit: unit)
                    var sources: [(String, LegendFit.Result)] = []
                    if case .text(let text) = resolved.face {
                        let parts = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
                        #expect(parts.count == fits.face.count)
                        sources += zip(parts, fits.face).map { ($0, $1) }
                    }
                    if let caption = resolved.caption, let fit = fits.caption { sources.append((caption, fit)) }
                    for (source, fit) in sources {
                        #expect(fit.size >= 6, "layer \(layer) \(key.row),\(key.col) @\(scale)")
                        #expect(source.isEmpty || !fit.text.isEmpty)
                        if fit.truncated { truncated[scale, default: []].insert(source) }
                        checked += 1
                    }
                }
            }
        }
        #expect(checked > 0)
        // Home, PgUp and PgDn have no short form: an ellipsis at scale 0.6 is accepted; at 1.0 nothing is cut.
        #expect(truncated[0.6] == ["Home", "PgUp", "PgDn"])
        #expect(truncated[1.0] == [])
    }

    @Test func fallbackHexFloor() {
        let unitKey = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        let fallback = ResolvedKey(face: .text("0x7E40"), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil,
                                   isFallback: true, badge: nil)
        let fits = KeyView.legendFits(for: fallback, key: unitKey, unit: 20)
        #expect(fits.face.count == 1)
        // Base 0.17 * 20 = 3.4 is raised to the floor, so a fitting legend is drawn at exactly 6.
        #expect(fits.face.allSatisfy { $0.size == 6 })
    }

    @Test func dimmedOpacity() {
        #expect(KeyView.dimmedFaceOpacity == 0.5)
        #expect(KeyView.faceOpacity(for: Self.plain(dimmed: true)) == 0.5)
        #expect(KeyView.faceOpacity(for: Self.plain()) == 1)
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpKeys` writes PNGs and prints the folder.
    @MainActor @Test func dumpKeys() throws {
        guard ProcessInfo.processInfo.environment["CORNIX_DUMP_KEYS"] != nil else { return }
        let layout = try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
        let name: (Int) -> String = { "L\($0)" }
        func fixture(_ layer: Int, _ row: Int, _ col: Int) -> ResolvedKey {
            LayerResolver.resolve(layout: layout, layer: layer, row: row, col: col, layerName: name)
        }
        let mouse = VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 1,
                               keymap: [[[0x00CD]]], customKeycodes: [], kle: Data("[]".utf8))
        let keys: [(String, ResolvedKey)] = [
            ("BT0", fixture(3, 3, 2)), ("BT1", fixture(3, 3, 1)), ("BT2", fixture(3, 3, 0)),
            ("CLR_BT", fixture(3, 7, 0)), ("SWITCH", fixture(3, 7, 1)), ("CLR_PEER", fixture(3, 7, 2)),
            ("Power", fixture(0, 5, 6)), ("Btn3", fixture(1, 5, 6)),
            ("MouseUp", LayerResolver.resolve(layout: mouse, layer: 0, row: 0, col: 0, layerName: name)),
            ("BT0-dimmed", fixture(4, 3, 2)),
            ("L3-dimmed-a", fixture(3, 5, 6)), ("L3-dimmed-b", fixture(3, 2, 3)),
            ("L4-dimmed-a", fixture(4, 5, 6)), ("L4-dimmed-b", fixture(4, 2, 3)),
            ("L4-dimmed-c", fixture(4, 7, 1)),
        ]
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cornix-keys", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for scale in [0.6, 1.0] {
            let unit = CGFloat((34 * scale).rounded())
            for (label, resolved) in keys {
                let view = KeyView(key: Self.key, resolved: resolved, unit: unit)
                    .padding(8)
                    .background(Color(white: 0.2))
                let renderer = ImageRenderer(content: view)
                renderer.scale = 8
                guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
                      let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                    Issue.record("render failed for \(label)")
                    continue
                }
                try png.write(to: folder.appendingPathComponent("\(label)-\(scale).png"))
            }
        }
        print("KEY PNGS: \(folder.path)")
    }
}
