import CoreGraphics
import Foundation

enum DisplayMode: String, CaseIterable {
    /// The whole layout, always.
    case full
    /// Hidden on the base layer; appears as soon as another layer is active.
    case layersOnly
    /// Only pressed keys light up and fade out, with ripples. Just for fun.
    case lightShow
    /// Light show on the base layer; off it, the active layer shows as a faint ghost under the lights.
    case lightShowLayers
    /// Heads-up display: just the active layer's name in a small pill, nothing else.
    case hud

    var title: String {
        switch self {
        case .full: return "Full Layout"
        case .layersOnly: return "Only Off the Base Layer"
        case .lightShow: return "Light Show"
        case .lightShowLayers: return "Light Show + Off-Base Layers"
        case .hud: return "HUD (Layer Name Only)"
        }
    }
}

enum LightShowPalette: String, CaseIterable {
    case rainbow, ledColors

    var title: String {
        switch self {
        case .rainbow: return "Rainbow"
        case .ledColors: return "Key LED Colors"
        }
    }
}

/// Which Navigator module sits on the keyboard. Both report as the keyboard's mouse,
/// so the app can't tell them apart; the user picks.
enum NavigatorModule: String, CaseIterable {
    case trackball, trackpad
    var title: String { rawValue.capitalized }
}

enum TrackballSide: String, CaseIterable {
    case left, middle, right
    var title: String { rawValue.capitalized }
}

final class Settings: ObservableObject {
    static let shared = Settings()

    static let suiteName = "dev.ttdua.cornix-ghost"

    private enum Key {
        static let opacity = "opacity"
        static let scale = "scale"
        static let dimWhenIdle = "dimWhenIdle"
        static let showHoldLabels = "showHoldLabels"
        static let showLEDColors = "showLEDColors"
        static let showCombos = "showCombos"
        static let ghostVisible = "ghostVisible"
        static let displayMode = "displayMode"
        static let lightShowPalette = "lightShowPalette"
        static let lightShowRipples = "lightShowRipples"
        static let hotkey = "hotkey" // old single show/hide preset, read once to carry it over
        static let shortcuts = "shortcuts"
        static let showTrackball = "showTrackball"
        static let trackballSide = "trackballSide"
        static let navigatorModule = "navigatorModule"
        static let navigatorModuleChosen = "navigatorModuleChosen"
        static let preciseTrackball = "preciseTrackball"
        static let autoTakeOver = "autoTakeOverFromKeymapp"
        static let layoutOverride = "layoutOverride"
        static let lastLayout = "lastLayout"
        static let windowOrigin = "windowOrigin"
        static let hudOrigin = "hudOrigin"
        static let placement = "placement"
        static let hudPlacement = "hudPlacement"
        static let screenID = "screenID"
        static let screenName = "screenName"
        static let checkForUpdates = "checkForUpdates"
        static let hideWhenUnplugged = "hideWhenUnplugged"
        static let updateCheckDay = "updateCheckDay"
        static let latestVersion = "latestVersion"
    }

    private let defaults: UserDefaults

    @Published var opacity: Double { didSet { defaults.set(opacity, forKey: Key.opacity) } }
    @Published var scale: Double { didSet { defaults.set(scale, forKey: Key.scale) } }
    @Published var dimWhenIdle: Bool { didSet { defaults.set(dimWhenIdle, forKey: Key.dimWhenIdle) } }
    @Published var showHoldLabels: Bool { didSet { defaults.set(showHoldLabels, forKey: Key.showHoldLabels) } }
    @Published var showLEDColors: Bool { didSet { defaults.set(showLEDColors, forKey: Key.showLEDColors) } }
    @Published var showCombos: Bool { didSet { defaults.set(showCombos, forKey: Key.showCombos) } }
    @Published var ghostVisible: Bool { didSet { defaults.set(ghostVisible, forKey: Key.ghostVisible) } }
    @Published var displayMode: DisplayMode { didSet { defaults.set(displayMode.rawValue, forKey: Key.displayMode) } }
    @Published var lightShowPalette: LightShowPalette { didSet { defaults.set(lightShowPalette.rawValue, forKey: Key.lightShowPalette) } }
    @Published var lightShowRipples: Bool { didSet { defaults.set(lightShowRipples, forKey: Key.lightShowRipples) } }
    /// Global shortcuts; an action without an entry has none.
    @Published var shortcuts: [HotkeyAction: Shortcut] { didSet { saveShortcuts() } }
    @Published var showTrackball: Bool { didSet { defaults.set(showTrackball, forKey: Key.showTrackball) } }
    @Published var trackballSide: TrackballSide { didSet { defaults.set(trackballSide.rawValue, forKey: Key.trackballSide) } }
    @Published var navigatorModule: NavigatorModule { didSet { defaults.set(navigatorModule.rawValue, forKey: Key.navigatorModule) } }
    /// The user picked the module in the menu, so detection must not change it.
    var navigatorModuleChosen: Bool {
        get { defaults.bool(forKey: Key.navigatorModuleChosen) }
        set { defaults.set(newValue, forKey: Key.navigatorModuleChosen) }
    }
    /// Read the keyboard's own mouse interface (needs Input Monitoring) instead of guessing.
    @Published var preciseTrackball: Bool { didSet { defaults.set(preciseTrackball, forKey: Key.preciseTrackball) } }
    /// Ask Keymapp (through its API) to let go of the keyboard when it holds it.
    @Published var autoTakeOver: Bool { didSet { defaults.set(autoTakeOver, forKey: Key.autoTakeOver) } }
    /// A layout the user picked by hand; nil means "whatever is flashed on the keyboard".
    @Published var layoutOverride: String? { didSet { defaults.set(layoutOverride, forKey: Key.layoutOverride) } }
    /// Ask once a day for the newest version (sends only the platform and this version; see UpdateChecker).
    @Published var checkForUpdates: Bool { didSet { defaults.set(checkForUpdates, forKey: Key.checkForUpdates) } }
    /// Take the ghost off screen while no keyboard is connected.
    @Published var hideWhenUnplugged: Bool { didSet { defaults.set(hideWhenUnplugged, forKey: Key.hideWhenUnplugged) } }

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

    /// The UTC day (days since 1970) of the last answered update check.
    var updateCheckDay: Int? {
        get { defaults.object(forKey: Key.updateCheckDay) as? Int }
        set { defaults.set(newValue, forKey: Key.updateCheckDay) }
    }

    /// The newest version the last update check reported.
    var latestVersion: String? {
        get { defaults.string(forKey: Key.latestVersion) }
        set { defaults.set(newValue, forKey: Key.latestVersion) }
    }

    /// Last successfully shown layout, so the ghost has something to draw before the keyboard shows up.
    var lastLayout: String? {
        get { defaults.string(forKey: Key.lastLayout) }
        set { defaults.set(newValue, forKey: Key.lastLayout) }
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
            Key.dimWhenIdle: true,
            Key.showHoldLabels: true,
            Key.showLEDColors: true,
            Key.showCombos: true,
            Key.ghostVisible: true,
            Key.displayMode: DisplayMode.full.rawValue,
            Key.lightShowPalette: LightShowPalette.rainbow.rawValue,
            Key.lightShowRipples: true,
            Key.showTrackball: true,
            Key.trackballSide: TrackballSide.right.rawValue,
            Key.navigatorModule: NavigatorModule.trackball.rawValue,
            Key.preciseTrackball: false,
            Key.autoTakeOver: true,
            Key.checkForUpdates: true,
            Key.hideWhenUnplugged: true,
        ])
        opacity = defaults.double(forKey: Key.opacity)
        scale = defaults.double(forKey: Key.scale)
        dimWhenIdle = defaults.bool(forKey: Key.dimWhenIdle)
        showHoldLabels = defaults.bool(forKey: Key.showHoldLabels)
        showLEDColors = defaults.bool(forKey: Key.showLEDColors)
        showCombos = defaults.bool(forKey: Key.showCombos)
        ghostVisible = defaults.bool(forKey: Key.ghostVisible)
        displayMode = DisplayMode(rawValue: defaults.string(forKey: Key.displayMode) ?? "") ?? .full
        lightShowPalette = LightShowPalette(rawValue: defaults.string(forKey: Key.lightShowPalette) ?? "") ?? .rainbow
        lightShowRipples = defaults.bool(forKey: Key.lightShowRipples)
        shortcuts = Self.loadShortcuts(defaults)
        showTrackball = defaults.bool(forKey: Key.showTrackball)
        trackballSide = TrackballSide(rawValue: defaults.string(forKey: Key.trackballSide) ?? "") ?? .right
        navigatorModule = NavigatorModule(rawValue: defaults.string(forKey: Key.navigatorModule) ?? "") ?? .trackball
        preciseTrackball = defaults.bool(forKey: Key.preciseTrackball)
        autoTakeOver = defaults.bool(forKey: Key.autoTakeOver)
        layoutOverride = defaults.string(forKey: Key.layoutOverride)
        checkForUpdates = defaults.bool(forKey: Key.checkForUpdates)
        hideWhenUnplugged = defaults.bool(forKey: Key.hideWhenUnplugged)
    }
}
