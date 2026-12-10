import Combine

/// Overlay state the ghost and its menu bind to. Visibility lives in `Settings.ghostVisible`.
final class GhostModel: ObservableObject {
    @Published var isEditing = false
    /// Hotkey held: show the ghost at full strength, whatever the mode.
    @Published var isPeeking = false
    /// What the keyboard session reports; drives the menu status and Hide When Unplugged.
    @Published var connection: ConnectionState = .notConnected
    /// The keyboard layout; setting it recomputes `keys` and keeps `layerIndex` in range.
    @Published var layout: VialLayout? {
        didSet {
            keys = layout.map(Self.geometry(of:)) ?? []
            keyBounds = keys.isEmpty ? nil : KeyBounds(keys: keys)
            updateCentreGap()
            layerIndex = min(layerIndex, max((layout?.layerCount ?? 1) - 1, 0))
            refreshResolved()
        }
    }
    @Published private(set) var layerIndex = 0 {
        didSet { if layerIndex != oldValue { refreshResolved() } }
    }
    /// Key geometry for `layout`, computed once per layout.
    private(set) var keys: [KLEKey] = []
    /// Bounds of `keys`; nil without keys.
    private(set) var keyBounds: KeyBounds?
    /// What each of `keys` shows on the current layer, computed once per layout or layer change.
    private(set) var resolvedKeys: [ResolvedKey] = []

    /// The free span between the left and right halves, in key units.
    private(set) var centreGapMinX = 0.0
    private(set) var centreGap = 0.0

    /// Key geometry for a layout; an unreadable KLE gives no keys (the placeholder shows) and is logged.
    private static func geometry(of layout: VialLayout) -> [KLEKey] {
        do {
            return try KLEGeometry.keys(fromKLE: layout.kle)
        } catch {
            Log.debug("KLE geometry failed: \(error)")
            return []
        }
    }

    private func updateCentreGap() {
        let left = keys.filter(\.isLeft), right = keys.filter { !$0.isLeft }
        guard !left.isEmpty, !right.isEmpty else { centreGapMinX = 0; centreGap = 0; return }
        let (l, r) = (KeyBounds(keys: left).maxX, KeyBounds(keys: right).minX)
        centreGapMinX = l
        centreGap = max(r - l, 1)
    }

    private func refreshResolved() {
        guard let layout else { resolvedKeys = []; return }
        resolvedKeys = keys.map { LayerResolver.resolve(layout: layout, layer: layerIndex, row: $0.row, col: $0.col) }
    }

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
