import AppKit
import SwiftUI
import Testing
@testable import CornixGhost

/// Every `LegendTable` legend stays within four characters per line and the key cap width, at both display scales.
/// `NSFont` approximates SwiftUI's rounded font and covers width only; the PNG dump is the visual confirmation.
@Suite struct LegendTableFitTests {
    private static let scales: [Double] = [0.6, 1.0]

    private static func width(_ text: String, size: CGFloat) -> CGFloat {
        let base = NSFont.systemFont(ofSize: size, weight: .medium)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
        return NSAttributedString(string: text, attributes: [.font: font]).size().width
    }

    private static var tableCodes: [UInt16] {
        LegendTable.rows.flatMap { Array($0.range) }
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
                    #expect(caption.count <= 4, "caption \(caption) code \(hex)")
                    let w = Self.width(caption, size: unit * 0.15)
                    #expect(w <= limit, "caption \(caption) code \(hex) scale \(scale): \(w) > \(limit)")
                }
            }
        }
    }

    /// Manual aid: `CORNIX_DUMP_KEYS=1 swift test --filter dumpMagicRow` writes PNGs to /tmp/magic-legends.
    @MainActor @Test func dumpMagicRow() throws {
        guard ProcessInfo.processInfo.environment["CORNIX_DUMP_KEYS"] != nil else { return }
        let folder = URL(fileURLWithPath: "/tmp/magic-legends", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let codes = Array(0x7000...0x7022).map(UInt16.init)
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
                Issue.record("render failed scale \(scale)")
                continue
            }
            try png.write(to: folder.appendingPathComponent("magic-\(scale).png"))
        }
    }
}
