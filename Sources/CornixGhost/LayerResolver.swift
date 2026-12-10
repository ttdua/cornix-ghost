/// What one key shows on a layer, after transparent keys fall through.
struct ResolvedKey: Equatable {
    var legend: String
    /// The legend comes from a lower layer through `KC_TRNS`.
    var dimmed: Bool
    /// The layer the key switches to, if it is a layer key.
    var tintLayer: Int?
}

enum LayerResolver {
    private static let empty = ResolvedKey(legend: "", dimmed: false, tintLayer: nil)

    /// Out-of-range layer, row or column gives an empty key.
    static func resolve(layout: VialLayout, layer: Int, row: Int, col: Int) -> ResolvedKey {
        guard layout.keymap.indices.contains(layer), row >= 0, col >= 0 else { return empty }
        for index in stride(from: layer, through: 0, by: -1) {
            let rows = layout.keymap[index]
            guard rows.indices.contains(row), rows[row].indices.contains(col) else { return empty }
            let legend = KeycodeLegends.legend(for: rows[row][col], custom: layout.customKeycodes)
            if legend.isTransparent { continue }
            return ResolvedKey(legend: legend.text, dimmed: index != layer, tintLayer: legend.targetLayer)
        }
        return empty
    }
}
