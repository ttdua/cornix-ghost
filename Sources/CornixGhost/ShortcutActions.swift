import Foundation

/// Runs what a global shortcut asks for. Kept out of `AppDelegate` so the dispatch can be tested.
@MainActor
final class ShortcutActions {
    /// A shorter hold of the show/hide shortcut is a tap (toggle); a longer one only peeks.
    static let tapThreshold: TimeInterval = 0.35

    private let model: GhostModel
    private let settings: Settings
    private let snapToPointer: () -> Void
    private let beginUnlock: () -> Void
    private var toggleDownAt: Date?

    init(model: GhostModel, settings: Settings, snapToPointer: @escaping () -> Void, beginUnlock: @escaping () -> Void) {
        self.model = model
        self.settings = settings
        self.snapToPointer = snapToPointer
        self.beginUnlock = beginUnlock
    }

    func perform(_ action: HotkeyAction, pressed: Bool) {
        if action == .toggleGhost {
            if pressed { togglePressed() } else { toggleReleased() }
            return
        }
        guard pressed else { return }
        Log.debug("Shortcut: \(action.rawValue)")
        switch action {
        case .toggleGhost: break
        case .editPosition: model.isEditing.toggle()
        case .snapToPointer: snapToPointer()
        case .opacityUp: stepOpacity(by: 0.1)
        case .opacityDown: stepOpacity(by: -0.1)
        case .sizeUp: stepScale(by: 0.1)
        case .sizeDown: stepScale(by: -0.1)
        case .nextDisplayMode: nextDisplayMode()
        case .nextLayer: model.step(by: 1)
        case .previousLayer: model.step(by: -1)
        case .baseLayer: model.resetLayer()
        case .unlockLive: beginUnlock()
        }
    }

    // MARK: Show/hide shortcut: tap toggles the ghost, hold peeks at it

    private func togglePressed() {
        guard toggleDownAt == nil else { return } // ignore auto-repeat
        toggleDownAt = Date()
        model.isPeeking = true
    }

    private func toggleReleased() {
        let held = Date().timeIntervalSince(toggleDownAt ?? Date())
        toggleDownAt = nil
        model.isPeeking = false
        if held < Self.tapThreshold { settings.ghostVisible.toggle() }
        Log.debug(String(format: "Hotkey held %.2fs, ghost visible: %@", held, settings.ghostVisible ? "yes" : "no"))
    }

    // MARK: Steps

    private func stepOpacity(by step: Double) {
        settings.opacity = (min(max(settings.opacity + step, 0.1), 1.0) * 20).rounded() / 20
    }

    private func stepScale(by step: Double) {
        let range = OverlayController.scaleRange
        settings.scale = (min(max(settings.scale + step, range.lowerBound), range.upperBound) * 20).rounded() / 20
    }

    private func nextDisplayMode() {
        let modes = DisplayMode.allCases
        settings.displayMode = modes[((modes.firstIndex(of: settings.displayMode) ?? 0) + 1) % modes.count]
    }
}
