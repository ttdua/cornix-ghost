import Combine

/// What the unlock hint in the ghost shows. Kept apart from `GhostModel`, so the countdown never re-evaluates the ghost.
final class UnlockPromptState: ObservableObject {
    @Published private(set) var isUnlocking = false
    @Published private(set) var keys: [MatrixPosition] = []
    @Published private(set) var remaining: Int?

    /// `.unlocking` starts or updates the hint, `.live` and `.cached` end it; key diffs are ignored.
    func apply(_ event: LiveEvent) {
        switch event {
        case .unlocking(let keys, let remaining):
            if self.keys != keys { self.keys = keys }
            if self.remaining != remaining { self.remaining = remaining }
            if !isUnlocking { isUnlocking = true }
        case .live, .cached:
            guard isUnlocking else { return }
            isUnlocking = false
            keys = []
            remaining = nil
        case .keys:
            break
        }
    }
}

enum UnlockPrompt {
    /// "Hold A + S" from the cached layer 0; a key without a legend reads "row,col".
    static func text(keys: [MatrixPosition], layout: VialLayout?) -> String {
        "Hold " + keys.map { legend(at: $0, layout: layout) }.joined(separator: " + ")
    }

    private static func legend(at position: MatrixPosition, layout: VialLayout?) -> String {
        let fallback = "\(position.row),\(position.col)"
        guard let layout else { return fallback }
        let key = LayerResolver.resolve(layout: layout, layer: 0, row: position.row, col: position.col,
                                        layerName: { "Layer \($0)" })
        let name: String
        switch key.face {
        case .text(let text): name = text
        case .icon(let icon): name = icon.label
        }
        let legend = name.split(whereSeparator: \.isNewline).joined(separator: " ")
        return legend.isEmpty ? fallback : legend
    }
}
