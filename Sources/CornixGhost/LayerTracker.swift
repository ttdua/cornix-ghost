/// Follows the active layer from matrix diffs, the keymap and a monotonic instant. No clock, timer or I/O.
struct LayerTracker {
    typealias Instant = ContinuousClock.Instant

    /// What a held key did when it was pressed. A release undoes exactly this.
    private struct Press {
        var code: UInt16?
        var layer: Int
        var action: LayerAction? { code.flatMap(LayerAction.decode) }
    }

    private var stack = LayerStack()
    private var timing = LayerTapTiming()
    private var presses: [MatrixPosition: Press] = [:]
    private var baseline: Set<MatrixPosition> = []

    init() {}

    var activeLayer: Int { stack.activeLayer }

    /// The next `LT` hold threshold, or nil.
    var deadline: Instant? { timing.deadline }

    /// The layer a held key was pressed on, or nil when it is not held.
    func pressLayer(of position: MatrixPosition) -> Int? { presses[position]?.layer }

    mutating func apply(pressed: Set<MatrixPosition>, at now: Instant, keymap: [[[UInt16]]]) {
        stack.layerCount = keymap.count
        expire(at: now)
        let released = baseline.subtracting(pressed).sorted()
        let pushed = pressed.subtracting(baseline).sorted()
        baseline = pressed
        for position in released { release(position, at: now) }
        for position in pushed { press(position, at: now, keymap: keymap) }
    }

    /// Turns every `LT` whose threshold has passed at `now` into a hold.
    mutating func expire(at now: Instant) {
        for position in timing.due(at: now) { hold(position) }
    }

    /// Clears every layer but keeps the diff baseline, so a key still held stays inert until pressed again.
    mutating func resetLayers() {
        stack = LayerStack(layerCount: stack.layerCount)
        timing.reset()
        presses = presses.mapValues { Press(code: nil, layer: $0.layer) }
    }

    /// Clears every layer and the diff baseline.
    mutating func resetAll() {
        resetLayers()
        presses = [:]
        baseline = []
    }

    // MARK: Press

    private mutating func press(_ position: MatrixPosition, at now: Instant, keymap: [[[UInt16]]]) {
        for pending in timing.pending where pending != position { hold(pending) }
        let code = stack.resolve(position, in: keymap)
        presses[position] = Press(code: code, layer: stack.activeLayer)
        guard let action = code.flatMap(LayerAction.decode), isInLayout(action) else { return }
        applyPress(action, at: position, now: now)
    }

    private mutating func applyPress(_ action: LayerAction, at position: MatrixPosition, now: Instant) {
        switch action {
        case .momentary(let layer):
            stack.momentary[position] = layer
        case .toggle(let layer):
            toggle(layer)
        case .to(let layer):
            stack.toggled = [layer]
            stack.oneShot = nil
        case .defaultLayer(let layer):
            stack.defaultLayer = layer
        case .oneShot(let layer):
            stack.momentary[position] = layer
            stack.oneShot = layer
        case .layerTap:
            timing.pressLT(position, at: now)
        case .tapToggle(let layer):
            stack.momentary[position] = layer
            timing.pressTT(position, layer: layer, at: now)
        }
    }

    private mutating func toggle(_ layer: Int) {
        if stack.toggled.remove(layer) == nil { stack.toggled.insert(layer) }
    }

    private mutating func hold(_ position: MatrixPosition) {
        timing.settle(position)
        if case .layerTap(let layer) = presses[position]?.action { stack.momentary[position] = layer }
    }

    private func isInLayout(_ action: LayerAction) -> Bool {
        switch action {
        case .momentary(let n), .toggle(let n), .to(let n), .defaultLayer(let n),
             .oneShot(let n), .layerTap(let n), .tapToggle(let n):
            return n < stack.layerCount
        }
    }

    // MARK: Release

    private mutating func release(_ position: MatrixPosition, at now: Instant) {
        guard let press = presses.removeValue(forKey: position), let code = press.code else { return }
        guard let action = LayerAction.decode(code), isInLayout(action) else {
            consumeOneShot(afterReleasing: code)
            return
        }
        applyRelease(action, at: position, now: now)
    }

    private mutating func applyRelease(_ action: LayerAction, at position: MatrixPosition, now: Instant) {
        switch action {
        case .momentary, .oneShot, .layerTap:
            stack.momentary[position] = nil
            timing.settle(position)
        case .tapToggle(let layer):
            stack.momentary[position] = nil
            if timing.releaseTT(position, layer: layer, at: now) { toggle(layer) }
        case .toggle, .to, .defaultLayer:
            break
        }
        if case .oneShot = action { return }
        consumeOneShot(afterReleasing: nil)
    }

    /// A released non-modifier key (nil stands for a layer key) ends a pending one-shot layer.
    private mutating func consumeOneShot(afterReleasing code: UInt16?) {
        if let code, LayerAction.isModifier(code) { return }
        stack.oneShot = nil
    }
}
