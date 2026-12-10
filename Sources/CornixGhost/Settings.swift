import CoreGraphics
import Foundation

enum DisplayMode: String, CaseIterable {
    /// The ghost panel: the layer badge on the placeholder canvas.
    case panel
    /// Heads-up display: just the active layer's name in a small pill, nothing else.
    case hud

    var title: String {
        switch self {
        case .panel: return "Panel"
        case .hud: return "HUD (Layer Name Only)"
        }
    }
}

final class Settings: ObservableObject {
    static let shared = Settings()

    static let suiteName = "dev.ttdua.cornix-ghost"

    private enum Key {
        static let opacity = "opacity"
        static let scale = "scale"
        static let ghostVisible = "ghostVisible"
        static let displayMode = "displayMode"
        static let hotkey = "hotkey" // old single show/hide preset, read once to carry it over
        static let shortcuts = "shortcuts"
        static let windowOrigin = "windowOrigin"
        static let hudOrigin = "hudOrigin"
        static let placement = "placement"
        static let hudPlacement = "hudPlacement"
        static let screenID = "screenID"
        static let screenName = "screenName"
    }

    private let defaults: UserDefaults

    @Published var opacity: Double { didSet { defaults.set(opacity, forKey: Key.opacity) } }
    @Published var scale: Double { didSet { defaults.set(scale, forKey: Key.scale) } }
    @Published var ghostVisible: Bool { didSet { defaults.set(ghostVisible, forKey: Key.ghostVisible) } }
    @Published var displayMode: DisplayMode { didSet { defaults.set(displayMode.rawValue, forKey: Key.displayMode) } }
    /// Global shortcuts; an action without an entry has none.
    @Published var shortcuts: [HotkeyAction: Shortcut] { didSet { saveShortcuts() } }

    static var defaultShortcuts: [HotkeyAction: Shortcut] {
        HotkeyAction.allCases.reduce(into: [:]) { $0[$1] = $1.defaultShortcut }
    }

    /// Saved as {action: shortcut or null}, so a cleared shortcut stays cleared and new actions get their default.
    private static func loadShortcuts(_ defaults: UserDefaults) -> [HotkeyAction: Shortcut] {
        var result = defaultShortcuts
        if let data = defaults.data(forKey: Key.shortcuts),
           let saved = try? JSONDecoder().decode([String: Shortcut?].self, from: data) {
            for (raw, shortcut) in saved {
                guard let action = HotkeyAction(rawValue: raw) else { continue }
                result[action] = shortcut
            }
        } else if let raw = defaults.string(forKey: Key.hotkey), let preset = HotkeyPreset(rawValue: raw) {
            result[.toggleGhost] = preset.shortcut // keep the show/hide hotkey picked before shortcuts were editable
        }
        return result
    }

    private func saveShortcuts() {
        let saved: [String: Shortcut?] = Dictionary(uniqueKeysWithValues: HotkeyAction.allCases.map { ($0.rawValue, shortcuts[$0]) })
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Key.shortcuts) }
    }

    /// Where the keyboard ghost sat before placements (0.7.1 and older): screen coordinates.
    /// Read once to carry the position over, then removed.
    var windowOrigin: CGPoint? {
        get { point(forKey: Key.windowOrigin) }
        set { setPoint(newValue, forKey: Key.windowOrigin) }
    }

    /// The same for the HUD.
    var hudOrigin: CGPoint? {
        get { point(forKey: Key.hudOrigin) }
        set { setPoint(newValue, forKey: Key.hudOrigin) }
    }

    /// Where the keyboard ghost sits on its screen; nil until it is placed.
    var placement: Placement? {
        get { placement(forKey: Key.placement) }
        set { setPlacement(newValue, forKey: Key.placement) }
    }

    /// Where the HUD sits; it has its own place, so switching modes doesn't move the keyboard ghost.
    var hudPlacement: Placement? {
        get { placement(forKey: Key.hudPlacement) }
        set { setPlacement(newValue, forKey: Key.hudPlacement) }
    }

    /// The screen the ghost sticks to (its display UUID); nil means the main display. It stays
    /// set while that screen is disconnected, so the ghost goes back when it returns.
    var screenID: String? {
        get { defaults.string(forKey: Key.screenID) }
        set { defaults.set(newValue, forKey: Key.screenID) }
    }

    /// That screen's name, to list it in the menu while it is disconnected.
    var screenName: String? {
        get { defaults.string(forKey: Key.screenName) }
        set { defaults.set(newValue, forKey: Key.screenName) }
    }

    private func placement(forKey key: String) -> Placement? {
        guard let saved = defaults.dictionary(forKey: key),
              let anchor = (saved["anchor"] as? String).flatMap(ScreenAnchor.init(rawValue:)) else { return nil }
        return Placement(anchor: anchor, marginX: saved["marginX"] as? Double ?? 0, marginY: saved["marginY"] as? Double ?? 0)
    }

    private func setPlacement(_ placement: Placement?, forKey key: String) {
        if let placement {
            defaults.set(["anchor": placement.anchor.rawValue, "marginX": placement.marginX, "marginY": placement.marginY], forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    private func point(forKey key: String) -> CGPoint? {
        guard let a = defaults.array(forKey: key) as? [Double], a.count == 2 else { return nil }
        return CGPoint(x: a[0], y: a[1])
    }

    private func setPoint(_ p: CGPoint?, forKey key: String) {
        if let p {
            defaults.set([Double(p.x), Double(p.y)], forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    /// The .app bundle uses its own domain; `swift run` builds share it through the suite name.
    private static var appDefaults: UserDefaults {
        Bundle.main.bundleIdentifier == nil ? (UserDefaults(suiteName: suiteName) ?? .standard) : .standard
    }

    init(defaults: UserDefaults = Settings.appDefaults) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.opacity: 0.85,
            Key.scale: 1.0,
            Key.ghostVisible: true,
            Key.displayMode: DisplayMode.panel.rawValue,
        ])
        opacity = defaults.double(forKey: Key.opacity)
        scale = defaults.double(forKey: Key.scale)
        ghostVisible = defaults.bool(forKey: Key.ghostVisible)
        // A stored mode that is no longer offered (the old list had five) falls back to the panel and is saved back.
        let mode = DisplayMode(rawValue: defaults.string(forKey: Key.displayMode) ?? "") ?? .panel
        displayMode = mode
        defaults.set(mode.rawValue, forKey: Key.displayMode)
        shortcuts = Self.loadShortcuts(defaults)
    }
}
