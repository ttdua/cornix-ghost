/// What one key shows on a layer, after transparent keys fall through.
struct ResolvedKey: Equatable {
    var face: Legend.Face
    /// Small text under the face: the target layer's name on a layer key other than `MO`, else the legend's caption (`LM` keeps its modifier caption).
    var caption: String?
    /// The legend comes from a lower layer through `KC_TRNS`.
    var dimmed: Bool
    /// The layer the key switches to, if it is a layer key.
    var tintLayer: Int?
    /// The shown layer when the key has its own assignment there and the layer is above 0, else nil.
    var ownLayer: Int?
    /// The face is the hex form of an unknown keycode.
    var isFallback: Bool
    /// Profile dot of a Bluetooth key, independent of the layer tint.
    var badge: ProfileDot?
    /// The key resets the keyboard or its pairings; drawn with a red outline.
    var isDestructive = false

    /// The text of a text face; empty for an icon.
    var text: String {
        if case .text(let string) = face { return string }
        return ""
    }
}

enum LayerResolver {
    private static let empty = ResolvedKey(face: .text(""), caption: nil, dimmed: false, tintLayer: nil, ownLayer: nil, isFallback: false, badge: nil)

    /// Out-of-range layer, row or column gives an empty key. `layerName` names the target of a layer key.
    static func resolve(layout: VialLayout, layer: Int, row: Int, col: Int,
                        layerName: (Int) -> String) -> ResolvedKey {
        guard layout.keymap.indices.contains(layer), row >= 0, col >= 0 else { return empty }
        for index in stride(from: layer, through: 0, by: -1) {
            let rows = layout.keymap[index]
            guard rows.indices.contains(row), rows[row].indices.contains(col) else { return empty }
            let legend = KeycodeLegends.legend(for: rows[row][col], custom: layout.customKeycodes)
            if legend.isTransparent { continue }
            let namesLayer = legend.layerOp != nil && legend.layerOp != .mo && legend.layerOp != .lm
            let caption = namesLayer ? legend.targetLayer.map(layerName) : legend.caption
            return ResolvedKey(face: legend.face, caption: caption, dimmed: index != layer,
                               tintLayer: legend.targetLayer,
                               ownLayer: index == layer && layer > 0 ? layer : nil,
                               isFallback: legend.isFallback, badge: legend.badge,
                               isDestructive: legend.isDestructive)
        }
        return empty
    }
}
