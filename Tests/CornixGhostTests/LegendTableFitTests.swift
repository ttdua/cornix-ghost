import AppKit
import SwiftUI
import Testing
@testable import CornixGhost

/// Every `LegendTable` legend stays within four characters per line and the key cap width, at both display scales.
/// `NSFont` approximates SwiftUI's rounded font and covers width only; the PNG dump is the visual confirmation.
@Suite struct LegendTableFitTests {
    private static let scales: [Double] = [0.6, 1.0]
    /// `LM` keys: captions carry up to five modifier glyphs, so only their width is bounded.
    private static let layerModsRange = LegendTable.lmRange

    private static func width(_ text: String, size: CGFloat) -> CGFloat {
        let base = NSFont.systemFont(ofSize: size, weight: .medium)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
        return NSAttributedString(string: text, attributes: [.font: font]).size().width
    }

    /// Codes this change added: the `0x5000-0x57FF` families and Dbg (0x7C02) and the specials from `0x7C14`.
    private static let newCodes: ClosedRange<UInt16> = 0x5000...0x57FF
    private static func isNew(_ code: UInt16) -> Bool { newCodes.contains(code) || code == 0x7C02 || (0x7C14...0x7C7B).contains(code) }

    private static var tableCodes: [UInt16] {
        LegendTable.rows.flatMap { Array($0.range) }
    }

    /// The real fit path (`LegendFit`, 6 pt floor): no new face line or caption is truncated.
    /// `LM` captions are covered by `layerModsCaptionTruncation`; `Make` (0x7C14) by `makeCaptionBorderline`.
    @Test func tableLegendsAreNotTruncated() {
        let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        for code in Self.tableCodes where Self.isNew(code) && !Self.layerModsRange.contains(code) && code != 0x7C14 {
            guard let legend = LegendTable.legend(for: code) else { continue }
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let resolved = ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
                let fits = KeyView.legendFits(for: resolved, key: key, unit: unit)
                for line in fits.face { #expect(!line.truncated, "face \(line.text) code \(String(code, radix: 16)) scale \(scale)") }
                if let caption = fits.caption {
                    #expect(!caption.truncated, "caption \(caption.text) code \(String(code, radix: 16)) scale \(scale)")
                }
            }
        }
    }

    /// `Make` is flagged truncated by `LegendFit` at scale 0.6 (width within the 0.96 margin only at SwiftUI's narrower
    /// measure; the PNG shows it whole) and fits at 1.0. Guarded so a change in either result is noticed.
    @Test func makeCaptionBorderline() {
        let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        let legend = LegendTable.legend(for: 0x7C14)!
        let resolved = ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
        #expect(KeyView.legendFits(for: resolved, key: key, unit: 34).caption?.truncated == false)
        #expect(KeyView.legendFits(for: resolved, key: key, unit: 20).caption?.truncated == true)
    }

    @Test func tableLegendsFitTheCap() {
        let codes = Self.tableCodes
        #expect(codes.count >= 37)
        for code in codes {
            guard let legend = LegendTable.legend(for: code) else { Issue.record("no legend \(code)"); continue }
            let hex = String(code, radix: 16)
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let limit = unit * 0.82
                if case .text(let text) = legend.face {
                    for line in text.split(separator: "\n") {
                        #expect(line.count <= 4, "face \(line) code \(hex)")
                        let w = Self.width(String(line), size: unit * 0.26)
                        #expect(w <= limit, "face \(line) code \(hex) scale \(scale): \(w) > \(limit)")
                    }
                }
                if let caption = legend.caption {
                    if !Self.layerModsRange.contains(code) {
                        #expect(caption.count <= 4, "caption \(caption) code \(hex)")
                    }
                    let w = Self.width(caption, size: unit * 0.15)
                    #expect(w <= limit, "caption \(caption) code \(hex) scale \(scale): \(w) > \(limit)")
                }
            }
        }
    }

    private static func lmCaptionTruncated(mods: UInt16, scale: Double) -> Bool {
        let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
        let legend = LegendTable.legend(for: 0x5000 + (1 << 5) + mods)!
        let resolved = ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
        return KeyView.legendFits(for: resolved, key: key, unit: CGFloat((34 * scale).rounded())).caption?.truncated ?? false
    }

    /// Measured through the real `LegendFit` path for all 32 `mods` values: at scale 0.6 the captions of three or
    /// more glyphs truncate (mods 7 11 13 14 15 19 21 22 23 25-31); at 1.0 only `R⇧⌃⌥⌘` (mods 31) does.
    @Test func layerModsCaptionTruncation() {
        for mods in UInt16(0)...0x1F {
            let glyphs = LegendTable.legend(for: 0x5000 + (1 << 5) + mods)?.caption?.count ?? 0
            for scale in Self.scales {
                let truncated = Self.lmCaptionTruncated(mods: mods, scale: scale)
                #expect(truncated == Self.expectedLMTruncation(glyphs: glyphs, scale: scale), "mods \(mods) glyphs \(glyphs) scale \(scale)")
            }
        }
    }

    /// Measured: at 0.6 every caption of three or more glyphs truncates; at 1.0 only the five-glyph one.
    private static func expectedLMTruncation(glyphs: Int, scale: Double) -> Bool { scale < 1 ? glyphs >= 3 : glyphs >= 5 }

    /// Single-modifier captions (⇧ ⌃ ⌥ ⌘ and their R forms) are never truncated.
    @Test func singleModifierLayerModsCaptionsFit() {
        for mods: UInt16 in [0x02, 0x01, 0x04, 0x08, 0x12, 0x11, 0x14, 0x18] {
            for scale in Self.scales { #expect(!Self.lmCaptionTruncated(mods: mods, scale: scale), "mods \(mods) scale \(scale)") }
        }
    }

    /// The widest caption `R⇧⌃⌥⌘` truncates through the real path, as existing multi-modifier legends do (accepted).
    @Test func widestLayerModsCaptionTruncatesAccepted() {
        for scale in Self.scales { #expect(Self.lmCaptionTruncated(mods: 0x1F, scale: scale), "scale \(scale)") }
    }

    @Test func lightingLegendsDrawnWhole() {
        for entry in LightingLegendTests.golden {
            let hex = LightingLegendTests.hex(entry.code)
            let legend = KeycodeLegends.legend(for: entry.code, custom: [])
            for scale in Self.scales {
                let unit = CGFloat((34 * scale).rounded())
                let key = KLEKey(row: 0, col: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
                let resolved = ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)
                let fits = KeyView.legendFits(for: resolved, key: key, unit: unit)

                #expect(fits.face.count == 1, "face lines code \(hex) scale \(scale)")
                for result in fits.face {
                    #expect(!result.truncated, "face \(result.text) code \(hex) scale \(scale)")
                    #expect(result.text == entry.face, "face \(result.text) code \(hex) scale \(scale)")
                    #expect(result.text.count <= 4, "face \(result.text) code \(hex) scale \(scale)")
                }
                #expect(fits.caption != nil, "caption missing code \(hex) scale \(scale)")
                guard let caption = fits.caption else { continue }
                #expect(!caption.truncated, "caption \(caption.text) code \(hex) scale \(scale)")
                #expect(caption.text == entry.caption, "caption \(caption.text) code \(hex) scale \(scale)")
                #expect(caption.text.count <= 4, "caption \(caption.text) code \(hex) scale \(scale)")
            }
        }
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpMagicRow` writes PNGs to /tmp/magic-legends.
    @MainActor @Test func dumpMagicRow() throws {
        try Self.dumpRow(codes: Array(0x7000...0x7022).map(UInt16.init), folder: "/tmp/magic-legends", name: "magic")
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpLightingRow` writes PNGs to /tmp/lighting-legends.
    @MainActor @Test func dumpLightingRow() throws {
        try Self.dumpRow(codes: LightingLegendTests.golden.map(\.code), folder: "/tmp/lighting-legends", name: "lighting")
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpSpecialRow` writes PNGs to /tmp/special-legends.
    @MainActor @Test func dumpSpecialRow() throws {
        let specials: [UInt16] = [0x7C02, 0x7C14, 0x7C15, 0x7C16, 0x7C18, 0x7C19, 0x7C1A, 0x7C1B, 0x7C1C, 0x7C1D, 0x7C1E,
                                  0x7C52, 0x7C53, 0x7C54, 0x7C55, 0x7C56, 0x7C57, 0x7C59, 0x7C73, 0x7C79, 0x7C7A, 0x7C7B]
        let dynamic: [UInt16] = [0x5700, 0x5763, 0x5764, 0x52E2, 0x5042, 0x5031, 0x5000 + (1 << 5) + 0x1F]
        try Self.dumpRow(codes: specials + dynamic, folder: "/tmp/special-legends", name: "special")
    }

    @MainActor private static func dumpRow(codes: [UInt16], folder: String, name: String) throws {
        guard ProcessInfo.processInfo.environment["CORNIX_DUMP_KEYS"] != nil else { return }
        let folder = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for scale in Self.scales {
            let unit = CGFloat((34 * scale).rounded())
            let columns = 12
            let rows = stride(from: 0, to: codes.count, by: columns).map { Array(codes[$0..<min($0 + columns, codes.count)]) }
            let board = VStack(alignment: .leading, spacing: 0) {
                ForEach(rows.indices, id: \.self) { r in
                    ZStack(alignment: .topLeading) {
                        ForEach(rows[r].indices, id: \.self) { c in
                            let key = KLEKey(row: 0, col: c, x: Double(c), y: 0, w: 1, h: 1, angle: 0, originX: 0, originY: 0)
                            let legend = LegendTable.legend(for: rows[r][c]) ?? Legend(face: .text("?"))
                            KeyView(key: key, resolved: ResolvedKey(face: legend.face, caption: legend.caption, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil), unit: unit, origin: .zero)
                        }
                    }
                    .frame(width: CGFloat(columns) * unit, height: unit, alignment: .topLeading)
                }
            }
            .padding(12)
            .background(Color(white: 0.2))
            let renderer = ImageRenderer(content: board)
            renderer.scale = 4
            guard let tiff = renderer.nsImage?.tiffRepresentation,
                  let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                Issue.record("render failed \(name) scale \(scale)")
                continue
            }
            try png.write(to: folder.appendingPathComponent("\(name)-\(scale).png"))
        }
    }
}
