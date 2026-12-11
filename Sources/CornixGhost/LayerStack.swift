/// The set of layers that are on, and the active layer they imply. Pure state, no timing.
struct LayerStack {
    static let transparent: UInt16 = 0x0001

    var defaultLayer = 0
    var momentary: [MatrixPosition: Int] = [:]
    var toggled: Set<Int> = []
    var oneShot: Int?
    /// Layers `>= layerCount` are ignored. Unbounded until a keymap is seen.
    var layerCount = Int.max

    /// Every layer that is on, highest first. Always contains at least one entry.
    var onLayers: [Int] {
        var layers: Set<Int> = [defaultLayer]
        layers.formUnion(momentary.values)
        layers.formUnion(toggled)
        if let oneShot { layers.insert(oneShot) }
        let valid = layers.filter { $0 >= 0 && $0 < layerCount }.sorted(by: >)
        return valid.isEmpty ? [0] : valid
    }

    /// The highest of the default layer and every layer that is on.
    var activeLayer: Int { onLayers[0] }

    /// Resolves `position` through the on layers from the top, falling through `KC_TRNS`, then to layer 0.
    func resolve(_ position: MatrixPosition, in keymap: [[[UInt16]]]) -> UInt16? {
        for layer in onLayers {
            guard let code = Self.code(at: position, layer: layer, in: keymap) else { continue }
            if code != Self.transparent { return code }
        }
        // QMK falls back to the base layer when every layer that is on is transparent.
        return Self.code(at: position, layer: 0, in: keymap).flatMap { $0 == Self.transparent ? nil : $0 }
    }

    private static func code(at position: MatrixPosition, layer: Int, in keymap: [[[UInt16]]]) -> UInt16? {
        guard keymap.indices.contains(layer), keymap[layer].indices.contains(position.row),
              keymap[layer][position.row].indices.contains(position.col) else { return nil }
        return keymap[layer][position.row][position.col]
    }
}
