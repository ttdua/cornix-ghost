import Testing
@testable import CornixGhost

/// Every keycode in Entropy's list resolves to a real legend, except the codes listed as pending.
@Suite struct EntropyKeycodeCoverageTests {
    /// Codes that still fall back to hex; each group is claimed by a later change and must leave this set when it lands.
    static let pendingCodes: Set<UInt16> = [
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
