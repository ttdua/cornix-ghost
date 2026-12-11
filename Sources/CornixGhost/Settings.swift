import CoreGraphics
import Foundation

/// The display modes, in menu order.
enum DisplayMode: String, CaseIterable {
    case fullLayout
    case onlyOffBase
    case lightShow
    case lightShowLayers
    /// Heads-up display: just the active layer's name in a small pill, nothing else.
    case hud

    static let fallback: DisplayMode = .lightShowLayers

    var title: String {
        switch self {
        case .fullLayout: return "Full Layout"
        case .onlyOffBase: return "Only Off the Base Layer"
        case .lightShow: return "Light Show"
        case .lightShowLayers: return "Light Show + Off-Base Layers"
        case .hud: return "HUD (Layer Name Only)"
        }
    }

    /// Light Show modes draw the base layer's keys as a faint ghost when `showBaseGhost` is on.
    var usesBaseGhost: Bool { self == .lightShow || self == .lightShowLayers }

    /// Full Layout dims the base layer when `dimOnBase` is on.
    var usesDim: Bool { self == .fullLayout }

    var next: DisplayMode {
        let modes = Self.allCases
        return modes[(modes.firstIndex(of: self)! + 1) % modes.count]
    }

    /// Reads a stored value: `panel` (earlier builds) becomes Full Layout; a missing or unknown value becomes `fallback`.
    static func migrated(from stored: String?) -> DisplayMode {
        if stored == "panel" { return .fullLayout }
        return stored.flatMap(DisplayMode.init(rawValue:)) ?? fallback
    }
}

/// How key glows are coloured: by the shown layer, or by horizontal position across the board.
enum KeyColorMode: String, CaseIterable {
    case layerColors
    case rainbow
}

final class Settings: ObservableObject {
    static let shared = Settings()

    static let suiteName = "dev.ttdua.cornix-ghost"

    private enum Key {
        static let opacity = "opacity"
        static let scale = "scale"
        static let ghostVisible = "ghostVisible"
        static let hideWhenUnplugged = "hideWhenUnplugged"
        static let lockKeyboardOnQuit = "lockKeyboardOnQuit"
        static let displayMode = "displayMode"
        static let showBaseGhost = "showBaseGhost"
        static let dimOnBase = "dimOnBase"
        static let shortcuts = "shortcuts"
        static let placement = "placement"
        static let hudPlacement = "hudPlacement"
        static let screenID = "screenID"
        static let screenName = "screenName"
        static let layerNames = "layerNames"
        static let ripples = "ripples"
        static let keyColorMode = "keyColorMode"
    }

    private let defaults: UserDefaults

    @Published var opacity: Double { didSet { defaults.set(opacity, forKey: Key.opacity) } }
    @Published var scale: Double { didSet { defaults.set(scale, forKey: Key.scale) } }
    @Published var ghostVisible: Bool { didSet { defaults.set(ghostVisible, forKey: Key.ghostVisible) } }
    /// Hides the ghost while the keyboard is not connected; it returns on connect if `ghostVisible` is on.
    @Published var hideWhenUnplugged: Bool { didSet { defaults.set(hideWhenUnplugged, forKey: Key.hideWhenUnplugged) } }
    /// Sends `FE 08` when the app quits while the keyboard is live or may be unlocked. Off: the keyboard stays unlocked for the next launch.
    @Published var lockKeyboardOnQuit: Bool { didSet { defaults.set(lockKeyboardOnQuit, forKey: Key.lockKeyboardOnQuit) } }
    @Published var displayMode: DisplayMode { didSet { defaults.set(displayMode.rawValue, forKey: Key.displayMode) } }
    /// Light Show modes: draw the base layer's keys as a faint ghost.
    @Published var showBaseGhost: Bool { didSet { defaults.set(showBaseGhost, forKey: Key.showBaseGhost) } }
    /// Full Layout: dim the base layer's keys while idle.
    @Published var dimOnBase: Bool { didSet { defaults.set(dimOnBase, forKey: Key.dimOnBase) } }
    /// Pulses a wave to neighbouring keys on each press.
    @Published var ripples: Bool { didSet { defaults.set(ripples, forKey: Key.ripples) } }
    @Published var keyColorMode: KeyColorMode { didSet { defaults.set(keyColorMode.rawValue, forKey: Key.keyColorMode) } }
    /// Global shortcuts; an action without an entry has none.
    @Published var shortcuts: [HotkeyAction: Shortcut] { didSet { saveShortcuts() } }

    /// User names for layers, keyed by layer number as a string; a layer without an entry is "Layer n".
    @Published var layerNames: [String: String] {
        didSet {
            if let data = try? JSONEncoder().encode(layerNames) { defaults.set(data, forKey: Key.layerNames) }
        }
    }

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
        }
        return result
    }

    private func saveShortcuts() {
        let saved: [String: Shortcut?] = Dictionary(uniqueKeysWithValues: HotkeyAction.allCases.map { ($0.rawValue, shortcuts[$0]) })
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Key.shortcuts) }
    }

    /// Where the ghost sits on its screen; nil until it is placed.
    var placement: Placement? {
        get { placement(forKey: Key.placement) }
        set { setPlacement(newValue, forKey: Key.placement) }
    }

    /// Where the HUD sits; it has its own place, so switching modes doesn't move the ghost.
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
            Key.hideWhenUnplugged: false,
            Key.lockKeyboardOnQuit: false,
            Key.ripples: true,
            Key.keyColorMode: KeyColorMode.layerColors.rawValue,
        ])
        opacity = defaults.double(forKey: Key.opacity)
        scale = defaults.double(forKey: Key.scale)
        ghostVisible = defaults.bool(forKey: Key.ghostVisible)
        hideWhenUnplugged = defaults.bool(forKey: Key.hideWhenUnplugged)
        lockKeyboardOnQuit = defaults.bool(forKey: Key.lockKeyboardOnQuit)
        // Migrated on every load and saved back, so a fresh install stores the resolved mode.
        let mode = DisplayMode.migrated(from: defaults.string(forKey: Key.displayMode))
        displayMode = mode
        defaults.set(mode.rawValue, forKey: Key.displayMode)
        showBaseGhost = defaults.bool(forKey: Key.showBaseGhost)
        dimOnBase = defaults.object(forKey: Key.dimOnBase) as? Bool ?? true
        ripples = defaults.bool(forKey: Key.ripples)
        keyColorMode = KeyColorMode(rawValue: defaults.string(forKey: Key.keyColorMode) ?? "") ?? .layerColors
        shortcuts = Self.loadShortcuts(defaults)
        layerNames = defaults.data(forKey: Key.layerNames)
            .flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
    }
}
