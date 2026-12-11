/// What each key shows while the tracker follows the keyboard: a held key keeps the legend of the layer it was pressed on.
enum LayerLegends {
    static func resolve(layout: VialLayout, keys: [KLEKey], layer: Int, tracker: LayerTracker,
                        layerName: (Int) -> String) -> [ResolvedKey] {
        keys.map { key in
            let held = tracker.pressLayer(of: MatrixPosition(row: key.row, col: key.col))
            return LayerResolver.resolve(layout: layout, layer: held ?? layer, row: key.row, col: key.col,
                                         layerName: layerName)
        }
    }
}
