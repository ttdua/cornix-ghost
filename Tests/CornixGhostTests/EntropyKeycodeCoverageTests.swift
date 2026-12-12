import Testing
@testable import CornixGhost

/// Every keycode in Entropy's list resolves to a real legend, except the codes listed as pending.
@Suite struct EntropyKeycodeCoverageTests {
    /// Codes that still fall back to hex; each group is claimed by a later change and must leave this set when it lands.
    static let pendingCodes: Set<UInt16> = [
        // Backlight 0x7800-0x7806 (lighting change)
        0x7800, 0x7801, 0x7802, 0x7803, 0x7804, 0x7805, 0x7806,
        // RGB lighting 0x7820-0x7833 (lighting change)
        0x7820, 0x7821, 0x7822, 0x7823, 0x7824, 0x7825, 0x7826, 0x7827, 0x7828, 0x7829,
        0x782A, 0x782B, 0x782C, 0x782D, 0x782E, 0x782F, 0x7830, 0x7831, 0x7832, 0x7833,
        // RGB matrix 0x7840-0x784C (lighting change)
        0x7840, 0x7841, 0x7842, 0x7843, 0x7844, 0x7845, 0x7846, 0x7847, 0x7848, 0x7849,
        0x784A, 0x784B, 0x784C,
        // Remaining specials 0x7C02-0x7C7B (specials change)
        0x7C02, 0x7C14, 0x7C15, 0x7C16, 0x7C18, 0x7C19, 0x7C1A, 0x7C1B, 0x7C1C, 0x7C1D, 0x7C1E,
        0x7C52, 0x7C53, 0x7C54, 0x7C55, 0x7C56, 0x7C57, 0x7C59, 0x7C73, 0x7C79, 0x7C7A, 0x7C7B,
    ]

    private static func layout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    @Test func fixtureHasThreeHundredTenDistinctCodes() throws {
        let codes = try Fixtures.entropyKeycodes().map(\.code)
        #expect(codes.count == 310)
        #expect(Set(codes).count == 310)
    }

    @Test func noFallbackOutsidePending() throws {
        let custom = try Self.layout().customKeycodes
        for (code, name) in try Fixtures.entropyKeycodes() {
            let isFallback = KeycodeLegends.legend(for: code, custom: custom).isFallback
            let hex = "0x" + String(code, radix: 16, uppercase: true)
            if Self.pendingCodes.contains(code) {
                #expect(isFallback, "\(hex) \(name) is pending but already resolves")
            } else {
                #expect(!isFallback, "\(hex) \(name) falls back to hex")
            }
        }
    }
}
