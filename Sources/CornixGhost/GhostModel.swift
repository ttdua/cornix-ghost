import Combine
import Foundation

/// A key press remembered for the light show (ripples start from here).
struct LightEvent: Equatable {
    let index: Int
    let layer: Int
    let time: Date
}

/// Live state shown by the ghost: connection, layout, active layer and held keys.
/// Setters are internal so the docs renderer can stage scenes.
final class GhostModel: ObservableObject {
    enum Connection: Equatable {
        case searching, busy, connected, paused
        case failed(String)
    }

    enum KeymappLink: Equatable {
        /// Keymapp isn't involved (not running, or not holding the keyboard).
        case none
        /// Keymapp holds the keyboard; we can ask it to let go.
        case holdsKeyboard
        /// We asked Keymapp to disconnect and will hand the keyboard back on quit.
        case tookOver
        /// We gave the keyboard back to Keymapp.
        case handedBack
        case error(String)
    }

    @Published var connection: Connection = .searching
    @Published var layout: OryxLayout?
    @Published var layoutStatus = "No layout loaded"
    @Published var geometry: KeyboardGeometry = .voyager
    @Published var currentLayer = 0
    /// Held keys: Oryx key index -> layer that was active when the key went down.
    /// QMK resolves a key's action at press time, so a held layer key (e.g. MO/LT)
    /// keeps showing its own legend after the layer switches.
    @Published var pressed: [Int: Int] = [:]
    /// When each key was last released (fades in the light show).
    @Published var releasedAt: [Int: Date] = [:]
    @Published var lightEvents: [LightEvent] = []
    /// True right after a key press or layer change; drives idle dimming.
    @Published var isActive = false
    @Published var isEditing = false
    /// Hotkey held: show the ghost at full strength, whatever the mode.
    @Published var isPeeking = false
    @Published var keymapp: KeymappLink = .none
    /// Fixed time used by the docs renderer instead of the wall clock.
    @Published var renderDate: Date?
    /// A Navigator trackpad is plugged in (seen as a ZSA touch pad device).
    @Published var trackpadAttached = false

    let hid = OryxHID()
    let trackball = TrackballModel()
    let trackballMonitor = TrackballMonitor()
    let settings: Settings

    var clock: () -> Date = Date.init
    private var firmwareSerial: String?
    private var activeRef: LayoutRef?
    private var inFlight: LayoutRef?
    private var idleWork: DispatchWorkItem?
    private var pressedAt: [Int: Date] = [:]
    private var takeOverInProgress = false
    private var bag = Set<AnyCancellable>()

    /// Short taps are kept lit for at least this long so they are visible.
    private let minimumHighlight: TimeInterval = 0.14
    private let idleDelay: TimeInterval = 2.5
    static let lightEventLifetime: TimeInterval = 1.6

    init(settings: Settings) {
        self.settings = settings
    }

    func start() {
        hid.delegate = self
        let initial = settings.layoutOverride.flatMap(LayoutRef.init(userInput:))
            ?? settings.lastLayout.flatMap(LayoutRef.init(userInput:))
        if let initial { loadLayout(initial) }
        hid.start()

        trackballMonitor.model = trackball
        trackballMonitor.shouldAttributeSystemEvent = { [weak self] in
            guard let self else { return false }
            return self.isOnMouseLayer || self.trackball.state.scrollArmed
        }
        trackballMonitor.start()
        detectTrackpad()
        settings.$preciseTrackball
            .sink { [weak self] enabled in self?.trackballMonitor.setPrecise(enabled) }
            .store(in: &bag)
    }

    // MARK: Layers

    var layers: [OryxLayer] { layout?.revision.sortedLayers ?? [] }

    func layer(at position: Int) -> OryxLayer? {
        layers.first { $0.position == position }
    }

    var currentLayerTitle: String {
        layer(at: currentLayer)?.title ?? "Layer \(currentLayer)"
    }

    /// The current layer is a mouse layer (mouse buttons, drag-scroll or Navigator keys on it).
    var isOnMouseLayer: Bool {
        guard let layer = layer(at: currentLayer) else { return false }
        let title = layer.title.lowercased()
        if title.contains("mouse") || title.contains("trackball") || title.contains("trackpad") { return true }
        for key in layer.keys where Self.codes(of: key).contains(where: Self.isMouseCode) {
            return true
        }
        return false
    }

    /// Looks for a Navigator trackpad; picks the trackpad widget unless the user chose a module.
    func detectTrackpad() {
        let attached = TrackballMonitor.trackpadAttached
        if attached != trackpadAttached {
            trackpadAttached = attached
            Log.debug("Navigator trackpad \(attached ? "detected" : "not found")")
        }
        if attached && !settings.navigatorModuleChosen && settings.navigatorModule != .trackpad {
            settings.navigatorModule = .trackpad
        }
    }

    /// Some layer counts as a mouse layer, so the heuristic can attribute pointer motion.
    var layoutHasMouseLayer: Bool {
        layers.contains { layer in
            let title = layer.title.lowercased()
            if title.contains("mouse") || title.contains("trackball") || title.contains("trackpad") { return true }
            return layer.keys.contains { key in Self.codes(of: key).contains(where: Self.isMouseCode) }
        }
    }

    /// The layout has Navigator trackball keycodes, so there's probably a trackball attached.
    var layoutUsesTrackball: Bool {
        for layer in layers {
            for key in layer.keys where Self.codes(of: key).contains(where: Self.isNavigatorCode) {
                return true
            }
        }
        return false
    }

    static func codes(of key: OryxKey) -> [String] {
        var out: [String] = []
        if let c = key.tap?.code { out.append(c) }
        if let c = key.hold?.code { out.append(c) }
        return out
    }

    static func isNavigatorCode(_ code: String) -> Bool {
        code.hasPrefix("NAVIGATOR_") || code == "DRAG_SCROLL" || code == "TOGGLE_SCROLL"
    }

    static func isMouseCode(_ code: String) -> Bool {
        code.hasPrefix("KC_MS_") || code.hasPrefix("MS_") || code.hasPrefix("KC_BTN") || isNavigatorCode(code)
    }

    /// Combos defined for the active layer.
    var activeCombos: [OryxCombo] {
        (layout?.revision.combos ?? []).filter { ($0.layerIdx ?? 0) == currentLayer }
    }

    // MARK: Layout loading

    var firmwareLayout: LayoutRef? {
        firmwareSerial.flatMap { LayoutRef(serial: $0, geometry: KeyboardGeometry.matching(hid.productName)?.id) }
    }

    func resolveLayout() {
        if let text = settings.layoutOverride, let ref = LayoutRef(userInput: text) {
            loadLayout(ref)
        } else if let ref = firmwareLayout {
            loadLayout(ref)
        }
    }

    func setLayoutOverride(_ text: String?) {
        settings.layoutOverride = text
        resolveLayout()
    }

    func reloadLayout() {
        if let activeRef {
            loadLayout(activeRef, force: true)
        } else {
            resolveLayout()
        }
    }

    func loadLayout(_ ref: LayoutRef, force: Bool = false) {
        if !force, ref == activeRef, layout != nil || inFlight == ref { return }
        activeRef = ref
        inFlight = ref
        layoutStatus = "Loading \(ref)…"
        Task { @MainActor [weak self] in
            defer { if self?.inFlight == ref { self?.inFlight = nil } }
            do {
                let (layout, source) = try await LayoutStore.load(ref, force: force)
                guard let self, self.activeRef == ref else { return }
                self.apply(layout: layout)
                self.layoutStatus = "\(layout.title) · \(layout.revision.hashId) (\(source))"
                self.settings.lastLayout = LayoutRef(
                    hashId: layout.hashId,
                    revisionId: ref.isLatest ? "latest" : layout.revision.hashId,
                    geometry: layout.geometry ?? ref.geometry
                ).storageString
                Log.debug("Layout loaded: \(self.layoutStatus), \(layout.revision.combos?.count ?? 0) combos")
            } catch {
                guard let self, self.activeRef == ref else { return }
                self.layoutStatus = "Couldn't load \(ref): \(error.localizedDescription)"
                Log.debug(self.layoutStatus)
            }
        }
    }

    func apply(layout: OryxLayout) {
        self.layout = layout
        let name = layout.geometry ?? hid.productName
        geometry = KeyboardGeometry.matching(name) ?? KeyboardGeometry.badgeOnly(name: name ?? "Keyboard")
    }

    // MARK: Keymapp handoff

    /// Keymapp has the keyboard. Ask it (through its API) to let go, if allowed.
    private func keymappHoldsKeyboard() {
        guard KeymappAPI.isAvailable else {
            keymapp = .none
            return
        }
        KeymappAPI.async({ try KeymappAPI.status() }) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let status) where status.isKeyboardConnected:
                self.keymapp = .holdsKeyboard
                if self.settings.autoTakeOver { self.takeOverFromKeymapp() }
            case .success:
                self.keymapp = .none
            case .failure(let error):
                self.keymapp = .error(error.localizedDescription)
            }
        }
    }

    func takeOverFromKeymapp() {
        guard !takeOverInProgress else { return }
        takeOverInProgress = true
        KeymappAPI.async({ try KeymappAPI.disconnectKeyboard() }) { [weak self] result in
            guard let self else { return }
            self.takeOverInProgress = false
            switch result {
            case .success(true):
                Log.debug("Keymapp released the keyboard")
                self.keymapp = .tookOver
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.hid.reconnect() }
            case .success(false):
                self.keymapp = .error("Keymapp refused to disconnect")
            case .failure(let error):
                self.keymapp = .error(error.localizedDescription)
            }
        }
    }

    /// Close our handle and ask Keymapp to reconnect.
    func handBackToKeymapp() {
        hid.setPaused(true)
        KeymappAPI.async({ try KeymappAPI.connectAnyKeyboard() }) { [weak self] result in
            switch result {
            case .success: self?.keymapp = .handedBack
            case .failure(let error): self?.keymapp = .error(error.localizedDescription)
            }
        }
    }

    /// Synchronous variant for app termination.
    func handBackOnQuit() {
        guard keymapp == .tookOver else { return }
        hid.setPaused(true)
        _ = try? KeymappAPI.connectAnyKeyboard()
    }

    // MARK: Activity

    func markActive() {
        isActive = true
        idleWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.pressed.isEmpty {
                self.isActive = false
                self.pruneLightEvents()
            } else {
                self.markActive()
            }
        }
        idleWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + idleDelay, execute: work)
    }

    private func pruneLightEvents() {
        let cutoff = clock().addingTimeInterval(-Self.lightEventLifetime)
        lightEvents.removeAll { $0.time < cutoff }
        releasedAt = releasedAt.filter { $0.value > cutoff }
    }

    private func clearPressed() {
        pressed = [:]
        pressedAt = [:]
        trackball.setScrollArmed(false)
    }

    private func updateScrollArmed() {
        let scrollCodes: Set<String> = ["DRAG_SCROLL", "TOGGLE_SCROLL"]
        var armed = false
        for (index, layer) in pressed {
            guard let key = self.layer(at: layer)?.key(at: index) else { continue }
            if !scrollCodes.isDisjoint(with: Self.codes(of: key)) { armed = true }
        }
        trackball.setScrollArmed(armed)
    }
}

extension GhostModel: OryxHIDDelegate {
    func oryxHID(_ hid: OryxHID, didChange state: OryxHID.State) {
        switch state {
        case .searching: connection = .searching
        case .busy:
            connection = .busy
            keymappHoldsKeyboard()
        case .connected:
            connection = .connected
            // Firmware protocol v5 reports the layer right after pairing; older ones only on change.
            currentLayer = 0
        case .paused: connection = .paused
        case .failed(let message): connection = .failed(message)
        }
        clearPressed()
        detectTrackpad()
        markActive() // briefly undim so connection changes are noticed

        let layoutKnowsGeometry = KeyboardGeometry.matching(layout?.geometry) != nil
        if !layoutKnowsGeometry, let fromProduct = KeyboardGeometry.matching(hid.productName) {
            geometry = fromProduct
        }
        if let serial = state.serial, serial != firmwareSerial {
            firmwareSerial = serial
            Log.debug("Keyboard \(hid.productName ?? "?") reports layout \(serial)")
            resolveLayout()
        }
    }

    func oryxHID(_ hid: OryxHID, layerChanged layer: Int) {
        currentLayer = layer
        markActive()
    }

    func oryxHID(_ hid: OryxHID, keyAtRow row: Int, col: Int, pressed down: Bool) {
        guard let index = geometry.index(row: row, col: col) else { return }
        let now = clock()
        if down {
            pressedAt[index] = now
            pressed[index] = currentLayer
            lightEvents.append(LightEvent(index: index, layer: currentLayer, time: now))
            if lightEvents.count > 24 { lightEvents.removeFirst(lightEvents.count - 24) }
        } else {
            let downAt = pressedAt[index] ?? .distantPast
            let remaining = minimumHighlight - now.timeIntervalSince(downAt)
            if remaining <= 0 {
                release(index)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + remaining) { [weak self] in
                    // Skip if the key was pressed again in the meantime.
                    guard let self, self.pressedAt[index] == downAt else { return }
                    self.release(index)
                }
            }
        }
        updateScrollArmed()
        markActive()
    }

    private func release(_ index: Int) {
        pressed[index] = nil
        pressedAt[index] = nil
        releasedAt[index] = clock()
        updateScrollArmed()
    }
}
