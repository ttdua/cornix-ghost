import Foundation
import Testing
@testable import CornixGhost

/// Golden legends for QMK lighting keycodes `0x7800-0x784C`, in code order, taken from the spec.
@Suite struct LightingLegendTests {
    static let golden: [(code: UInt16, face: String, caption: String)] = [
        (0x7800, "BL", "On"), (0x7801, "BL", "Off"), (0x7802, "BL", "Tog"),
        (0x7803, "BL", "-"), (0x7804, "BL", "+"), (0x7805, "BL", "Step"), (0x7806, "BL", "Brth"),
        (0x7820, "RGB", "Tog"), (0x7821, "RGB", "Next"), (0x7822, "RGB", "Prev"),
        (0x7823, "RGB", "H+"), (0x7824, "RGB", "H-"), (0x7825, "RGB", "S+"), (0x7826, "RGB", "S-"),
        (0x7827, "RGB", "V+"), (0x7828, "RGB", "V-"), (0x7829, "RGB", "Sp+"), (0x782A, "RGB", "Sp-"),
        (0x782B, "RGB", "Pln"), (0x782C, "RGB", "Brth"), (0x782D, "RGB", "Rain"),
        (0x782E, "RGB", "Swrl"), (0x782F, "RGB", "Snak"), (0x7830, "RGB", "Knit"),
        (0x7831, "RGB", "Xms"), (0x7832, "RGB", "Grad"), (0x7833, "RGB", "Test"),
        (0x7840, "RM", "On"), (0x7841, "RM", "Off"), (0x7842, "RM", "Tog"), (0x7843, "RM", "Next"),
        (0x7844, "RM", "Prev"), (0x7845, "RM", "H+"), (0x7846, "RM", "H-"), (0x7847, "RM", "S+"),
        (0x7848, "RM", "S-"), (0x7849, "RM", "V+"), (0x784A, "RM", "V-"), (0x784B, "RM", "Sp+"),
        (0x784C, "RM", "Sp-"),
    ]

    @Test func allForty() {
        #expect(Self.golden.count == 40)
    }

    static func hex(_ code: UInt16) -> String {
        "0x" + String(code, radix: 16, uppercase: true)
    }

    @Test func goldenLegends() {
        for entry in Self.golden {
            let hex = Self.hex(entry.code)
            let legend = KeycodeLegends.legend(for: entry.code, custom: [])
            #expect(!legend.isFallback, "\(hex) is a fallback")
            #expect(!legend.isDestructive, "\(hex) is destructive")
            #expect(legend == Legend(face: .text(entry.face), caption: entry.caption), "\(hex)")
        }
    }

    @Test func backlight() {
        let captions = ["On", "Off", "Tog", "-", "+", "Step", "Brth"]
        for (offset, caption) in captions.enumerated() {
            let code = UInt16(0x7800 + offset)
            #expect(KeycodeLegends.legend(for: code, custom: []) == Legend(face: .text("BL"), caption: caption))
        }
    }

    @Test func underglowControls() {
        let expected: [(UInt16, String)] = [(0x7820, "Tog"), (0x7821, "Next"), (0x7822, "Prev"), (0x7829, "Sp+"), (0x782A, "Sp-")]
        for (code, caption) in expected {
            #expect(KeycodeLegends.legend(for: code, custom: []) == Legend(face: .text("RGB"), caption: caption))
        }
    }

    @Test func underglowPresets() {
        let captions = ["Pln", "Brth", "Rain", "Swrl", "Snak", "Knit", "Xms", "Grad", "Test"]
        for (offset, caption) in captions.enumerated() {
            let code = UInt16(0x782B + offset)
            #expect(KeycodeLegends.legend(for: code, custom: []) == Legend(face: .text("RGB"), caption: caption))
        }
    }

    @Test func rgbMatrix() {
        let expected: [(UInt16, String)] = [(0x7840, "On"), (0x7843, "Next"), (0x7845, "H+"), (0x784C, "Sp-")]
        for (code, caption) in expected {
            #expect(KeycodeLegends.legend(for: code, custom: []) == Legend(face: .text("RM"), caption: caption))
        }
    }

    @Test func betweenFamiliesAreFallback() {
        for code: UInt16 in [0x7807, 0x781F, 0x7834, 0x783F, 0x784D] {
            let hex = String(format: "0x%04X", code)
            #expect(KeycodeLegends.legend(for: code, custom: []) == Legend(face: .text(hex), isFallback: true))
        }
    }
}
