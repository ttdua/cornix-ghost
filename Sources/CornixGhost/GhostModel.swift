import Combine

/// Live mode as the menu sees it. The countdown also lives in `UnlockPromptState`, which is what the prompt observes.
enum LiveMode: Equatable {
    case cached
    case unlocking(keys: [MatrixPosition], remaining: Int?)
    case live
}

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
            rebuildPressStates()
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

    /// Live mode, read when the menu opens. Not published: nothing in the ghost depends on it, so a countdown
    /// tick must not re-evaluate the ghost.
    private(set) var liveMode = LiveMode.cached
    /// A lock is owed (e.g. after a failed poll), so Unlock… is unavailable. Read when the menu opens.
    var lockPending = false
    /// One press state per matrix position of `keys`, rebuilt with the layout.
    private(set) var pressStates: [MatrixPosition: KeyPressState] = [:]
    /// `pressStates` in the order of `keys`.
    private(set) var keyPressStates: [KeyPressState] = []
    /// What the last `.keys` event reported, so the next one only touches the positions that changed.
    private var pressed: Set<MatrixPosition> = []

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

    /// New states for the new layout: highlights never carry over, and the next diff starts empty.
    private func rebuildPressStates() {
        var states: [MatrixPosition: KeyPressState] = [:]
        keyPressStates = keys.map { key in
            let position = MatrixPosition(row: key.row, col: key.col)
            if let shared = states[position] { return shared }
            let state = KeyPressState()
            states[position] = state
            return state
        }
        pressStates = states
        pressed = []
    }

    /// Applies a live event: the mode, and press states only where the pressed set changed.
    /// Positions without a key in the layout are ignored. Nothing here notifies the model's own observers.
    func apply(_ event: LiveEvent) {
        switch event {
        case .unlocking(let keys, let remaining): liveMode = .unlocking(keys: keys, remaining: remaining)
        case .live: liveMode = .live
        case .cached:
            liveMode = .cached
            setPressed([])
        case .keys(let pressed): setPressed(pressed)
        }
    }

    private func setPressed(_ new: Set<MatrixPosition>) {
        let changes = PressedDiff.changes(old: pressed, new: new)
        pressed = new
        for position in changes.pressed { pressStates[position]?.pressed = true }
        for position in changes.released { pressStates[position]?.pressed = false }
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
