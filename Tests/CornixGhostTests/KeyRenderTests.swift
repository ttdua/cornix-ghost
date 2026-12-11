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
