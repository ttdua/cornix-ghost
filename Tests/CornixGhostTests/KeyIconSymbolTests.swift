import AppKit
import SwiftUI
import Testing
@testable import CornixGhost

@Suite struct KeyIconSymbolTests {
    static let symbols: [(KeyIcon, String)] = [
        (.spotlight, "magnifyingglass"), (.emoji, "face.smiling"), (.desktop, "desktopcomputer"),
        (.missionControl, "rectangle.3.group"), (.crop, "viewfinder"), (.shot, "camera.viewfinder"),
        (.lineLeft, "arrow.left.to.line"), (.lineRight, "arrow.right.to.line"), (.macro, "wand.and.stars"),
    ]
    static let drawn: [KeyIcon] = [.barLeft, .barRight, .blockNarrowLeft, .blockNarrowRight, .blockWideLeft, .blockWideRight]

    @Test func newSymbolCasesResolve() {
        for (icon, name) in Self.symbols {
            #expect(KeyIconSymbol.name(for: icon) == name)
            #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "symbol \(name)")
        }
    }

    @Test func drawnCasesHaveNoSymbol() {
        for icon in Self.drawn {
            #expect(KeyIconSymbol.name(for: icon) == nil, "\(icon)")
            #expect(icon.cursorArrow != nil, "\(icon)")
        }
        #expect(KeyIcon.bluetooth.cursorArrow == nil)
    }

    @Test func newCasesHaveLabels() {
        for icon in Self.symbols.map(\.0) + Self.drawn {
            #expect(!icon.label.isEmpty, "\(icon)")
        }
    }

    @Test func glyphPathIsNonEmptyAndInsideRect() {
        let rect = CGRect(x: 3, y: 5, width: 40, height: 24)
        for style in [ArrowCursorGlyph.Style.bar, .blockNarrow, .blockWide] {
            for left in [true, false] {
                let box = ArrowCursorGlyph(style: style, pointsLeft: left).path(in: rect).boundingRect
                #expect(!box.isEmpty, "\(style) \(left)")
                #expect(rect.insetBy(dx: -0.001, dy: -0.001).contains(box), "\(style) \(left)")
            }
        }
    }

    @Test func glyphMirrors() {
        let rect = CGRect(x: 0, y: 0, width: 40, height: 24)
        let l = ArrowCursorGlyph(style: .blockWide, pointsLeft: true).path(in: rect).boundingRect
        let r = ArrowCursorGlyph(style: .blockWide, pointsLeft: false).path(in: rect).boundingRect
        #expect(abs(l.minX - (rect.width - r.maxX)) < 0.001)
    }

    /// Mark (last, closed subpath) vs arrowhead tip at the smallest key size: half a 1 pt stroke plus 0.5 pt of clearance.
    @Test func markClearsArrowTip() {
        let rect = CGRect(x: 0, y: 0, width: 13.5, height: 9)
        for style in [ArrowCursorGlyph.Style.bar, .blockNarrow, .blockWide] {
            var subpaths: [[CGPoint]] = []
            ArrowCursorGlyph(style: style, pointsLeft: true).path(in: rect).forEach { element in
                switch element {
                case .move(let p): subpaths.append([p])
                case .line(let p): subpaths[subpaths.count - 1].append(p)
                default: break
                }
            }
            let markMaxX = subpaths.last!.map(\.x).max()!
            let tipMinX = subpaths.dropLast().flatMap { $0 }.map(\.x).min()!
            #expect(tipMinX - markMaxX >= 1.0, "\(style): gap \(tipMinX - markMaxX)")
        }
    }
}
