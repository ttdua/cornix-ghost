import Combine

/// Live mode as the menu sees it. The countdown also lives in `UnlockPromptState`, which is what the prompt observes.
enum LiveMode: Equatable {
    case cached
    case unlocking(keys: [MatrixPosition], remaining: Int?)
    case live
}

/// Overlay state the ghost and its menu bind to. Visibility lives in `Settings.ghostVisible`.
@MainActor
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
            tracker.resetAll()
            holdTimer?.schedule(deadline: nil)
            layerIndex = liveMode == .live ? 0 : min(layerIndex, max((layout?.layerCount ?? 1) - 1, 0))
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
        resolvedKeys = resolveAll(layout, names: settings.layerNames)
    }

    private func resolveAll(_ layout: VialLayout, names: [String: String]) -> [ResolvedKey] {
        LayerLegends.resolve(layout: layout, keys: keys, layer: layerIndex, tracker: tracker,
                             layerName: { Self.name(of: $0, in: names) })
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
        case .unlocking(let keys, let remaining):
            setMode(.unlocking(keys: keys, remaining: remaining))
        case .live:
            setMode(.live)
        case .cached:
            setMode(.cached)
            setPressed([])
        case .keys(let pressed):
            setPressed(pressed)
            if liveMode == .live { track(pressed) }
        }
    }

    // MARK: Layer tracking (live only)

    private var tracker = LayerTracker()
    private var holdTimer: LayerHoldTimer?
    private let now: () -> ContinuousClock.Instant
    /// Whether an `LT` hold wait is pending; for tests.
    var isHoldTimerPending: Bool { holdTimer?.isPending ?? false }

    /// Entering or leaving live starts the tracker from base again; layer 0 is shown.
    private func setMode(_ mode: LiveMode) {
        let wasLive = liveMode == .live
        liveMode = mode
        guard wasLive != (mode == .live) else { return }
        tracker.resetAll()
        holdTimer?.schedule(deadline: nil)
        if layerIndex != 0 { layerIndex = 0 }
        publishResolved()
    }

    /// Recomputes the legends after a held record changed; a layer change already did, and only changed keys differ.
    /// `names` defaults to the settings; the rename sink passes the new value, as `@Published` fires before it is stored.
    private func publishResolved(names: [String: String]? = nil) {
        guard let layout else { return }
        let fresh = resolveAll(layout, names: names ?? settings.layerNames)
        guard fresh != resolvedKeys else { return }
        objectWillChange.send()
        resolvedKeys = fresh
    }

    private func track(_ pressed: Set<MatrixPosition>) {
        guard let layout else { return }
        tracker.apply(pressed: pressed, at: now(), keymap: layout.keymap)
        syncTracked()
    }

    private func expireHolds(at deadline: ContinuousClock.Instant) {
        tracker.expire(at: deadline)
        syncTracked()
    }

    /// Follows the tracker: the layer, the legends of held keys (only those that changed redraw), and the one hold wait.
    private func syncTracked() {
        if layerIndex != tracker.activeLayer { layerIndex = tracker.activeLayer }
        publishResolved()
        holdTimer?.schedule(deadline: tracker.deadline)
    }

    private func setPressed(_ new: Set<MatrixPosition>) {
        let changes = PressedDiff.changes(old: pressed, new: new)
        pressed = new
        for position in changes.pressed { pressStates[position]?.pressed = true }
        for position in changes.released { pressStates[position]?.pressed = false }
    }

    private let settings: Settings
    private var bag = Set<AnyCancellable>()

    init(settings: Settings,
         now: @escaping () -> ContinuousClock.Instant = { .now },
         sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.settings = settings
        self.now = now
        holdTimer = LayerHoldTimer(now: now, sleep: sleep) { [weak self] in self?.expireHolds(at: $0) }
        // Renaming a layer must refresh the badge, the HUD and the layer-key captions.
        settings.$layerNames
            .sink { [weak self] names in
                self?.objectWillChange.send()
                self?.publishResolved(names: names)
            }
            .store(in: &bag)
    }

    /// The user's name for the layer, else "Layer n".
    var layerName: String { layerName(for: layerIndex) }

    func layerName(for layer: Int) -> String { Self.name(of: layer, in: settings.layerNames) }

    private static func name(of layer: Int, in names: [String: String]) -> String {
        names[String(layer)] ?? "Layer \(layer)"
    }

    /// Moves to another layer, wrapping at both ends; does nothing without a layout.
    func step(by delta: Int) {
        guard liveMode != .live, let count = layout?.layerCount, count > 0 else { return }
        layerIndex = (((layerIndex + delta) % count) + count) % count
    }

    /// Layer 0 in both modes; live keeps the diff baseline, so a key still held stays inert until pressed again.
    func resetLayer() {
        guard liveMode == .live else { layerIndex = 0; return }
        tracker.resetLayers()
        syncTracked()
    }
}
