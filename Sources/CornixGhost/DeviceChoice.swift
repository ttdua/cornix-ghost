import Foundation

/// Picks which attached Vial board to talk to. Pure, so it is tested without hardware.
enum DeviceChoice {
    /// Order: (1) the descriptor whose `uid` is `lastUsed`, (2) a product containing "Cornix", (3) any other board, (4) nil.
    /// A descriptor's `uid` is known only after an identify; the session fills it in from earlier identifies in this run,
    /// so rule 1 applies to boards already seen, and an unidentified board is judged by its product name.
    static func pick(_ candidates: [VialDescriptor], lastUsed: String?) -> VialDescriptor? {
        if let lastUsed, let match = candidates.first(where: { $0.uid == lastUsed }) { return match }
        return candidates.first(where: isCornix) ?? candidates.first
    }

    static func isCornix(_ descriptor: VialDescriptor) -> Bool {
        descriptor.product.range(of: "Cornix", options: .caseInsensitive) != nil
    }
}
