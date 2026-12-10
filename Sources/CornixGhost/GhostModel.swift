import Combine

/// Overlay state the ghost and its menu bind to. Visibility lives in `Settings.ghostVisible`.
final class GhostModel: ObservableObject {
    @Published var isEditing = false
    /// Hotkey held: show the ghost at full strength, whatever the mode.
    @Published var isPeeking = false
    /// The keyboard layout; setting it recomputes `keys` and keeps `layerIndex` in range.
    @Published var layout: VialLayout? {
        didSet {
            keys = layout.flatMap { try? KLEGeometry.keys(fromKLE: $0.kle) } ?? []
            layerIndex = min(layerIndex, max((layout?.layerCount ?? 1) - 1, 0))
        }
    }
    @Published private(set) var layerIndex = 0
    /// Key geometry for `layout`, computed once per layout.
    private(set) var keys: [KLEKey] = []

    private let settings: Settings
    private var bag = Set<AnyCancellable>()

    init(settings: Settings) {
        self.settings = settings
        // Renaming a layer must refresh the badge and HUD.
        settings.$layerNames
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &bag)
    }

    /// The user's name for the layer, else "Layer n".
    var layerName: String { settings.layerNames[String(layerIndex)] ?? "Layer \(layerIndex)" }

    /// Moves to another layer, wrapping at both ends; does nothing without a layout.
    func step(by delta: Int) {
        guard let count = layout?.layerCount, count > 0 else { return }
        layerIndex = (((layerIndex + delta) % count) + count) % count
    }

    func resetLayer() { layerIndex = 0 }
}
