import AppKit
import ServiceManagement

/// Renders `MenuLayout` as an `NSMenu`. Holds no state of its own: everything is read from `Context` at build time and
/// every action is a selector on `target`.
@MainActor
struct StatusMenuBuilder {
    struct Context {
        var settings: Settings
        var model: GhostModel
        var overlay: OverlayController
        var isManuallyPaused: Bool
        var layoutDate: Date?
        var launchAtLoginEnabled: Bool
    }

    let target: AnyObject
    let context: Context
    /// Computed once per build; five Keyboard rows read it.
    private let keyboardItems: [KeyboardMenu.Item]

    init(target: AnyObject, context: Context) {
        self.target = target
        self.context = context
        keyboardItems = KeyboardMenu.items(KeyboardMenu.Input(
            connection: context.model.connection, isManuallyPaused: context.isManuallyPaused,
            hideWhenUnplugged: context.settings.hideWhenUnplugged,
            lockKeyboardOnQuit: context.settings.lockKeyboardOnQuit,
            liveMode: context.model.liveMode, lockPending: context.model.lockPending))
    }

    private var settings: Settings { context.settings }
    private var model: GhostModel { context.model }

    func populate(_ menu: NSMenu) {
        menu.removeAllItems()
        let showLogin = MenuLayout.showsLaunchAtLogin(bundleExtension: Bundle.main.bundleURL.pathExtension)
        for entry in MenuLayout.topLevel(hasLayout: model.layout != nil) {
            if entry.id == .launchAtLogin, !showLogin { continue }
            if entry.id == .layoutDate, context.layoutDate == nil { continue } // cached, but its date is unreadable
            menu.addItem(render(entry))
        }
    }

    // MARK: Entries

    private func render(_ entry: MenuLayout.Entry) -> NSMenuItem {
        switch entry {
        case .separator: return .separator()
        case .info(let id, let title, _): return info(infoTitle(id, fallback: title))
        case .submenu(let title, _, let id, let children):
            let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            parent.submenu = submenu(id, children)
            return parent
        case .item(let id, let title, _): return row(id, title)
        }
    }

    private func submenu(_ id: MenuLayout.ItemID, _ children: [MenuLayout.Entry]) -> NSMenu {
        let sub = NSMenu()
        sub.autoenablesItems = false
        for child in children {
            if child.id == .baseGhost { sub.addItem(.separator()) }
            sub.addItem(render(child))
        }
        return sub
    }

    private func infoTitle(_ id: MenuLayout.ItemID, fallback: String) -> String {
        switch id {
        case .connectionStatus: GhostVisibility.statusText(model.connection)
        case .layoutDate: context.layoutDate.map { LayoutDateFormatter.text(for: $0) } ?? fallback
        default: fallback
        }
    }

    private func row(_ id: MenuLayout.ItemID, _ title: String) -> NSMenuItem {
        return switch id {
        case .showGhost: showGhost()
        case .resetLayer: item(title + shortcut(.baseLayer), #selector(AppDelegate.baseLayer))
        case .display(let mode): displayMode(mode, title)
        case .baseGhost: baseGhost(title)
        case .nextLayer: item(title + shortcut(.nextLayer), #selector(AppDelegate.nextLayer))
        case .previousLayer: item(title + shortcut(.previousLayer), #selector(AppDelegate.previousLayer))
        case .layerNames: item(title, #selector(AppDelegate.openLayerNames))
        case .editPosition:
            item((model.isEditing ? "Lock Position" : title) + shortcut(.editPosition), #selector(AppDelegate.toggleEditing))
        case .moveToPointer: item(title + shortcut(.snapToPointer), #selector(AppDelegate.snapToPointer))
        case .anchorGrid: anchorGrid()
        case .screen: screenMenu(title)
        case .resetPosition: item(title, #selector(AppDelegate.resetPosition))
        case .opacity:
            numberMenu(title, [("30%", 0.3), ("50%", 0.5), ("70%", 0.7), ("85%", 0.85), ("100%", 1.0)],
                       current: settings.opacity, action: #selector(AppDelegate.setOpacity(_:)))
        case .size:
            numberMenu(title, [
                ("Small (75%)", 0.75), ("Medium (100%)", 1.0), ("Large (130%)", 1.3), ("Extra Large (160%)", 1.6),
                ("Huge (200%)", 2.0), ("Giant (250%)", 2.5), ("Maximum (300%)", 3.0),
            ], current: settings.scale, action: #selector(AppDelegate.setScale(_:)))
        case .ripples: item(title, #selector(AppDelegate.toggleRipples), on: settings.ripples)
        case .colourMode: colourModeMenu(title)
        case .reloadLayout, .pause, .hideWhenUnplugged, .liveKeys, .lockKeyboardOnQuit:
            keyboardRow(id, title, keyboardItems)
        case .shortcuts: item(title, #selector(AppDelegate.openShortcuts))
        case .launchAtLogin: item(title, #selector(AppDelegate.toggleLoginItem), on: context.launchAtLoginEnabled)
        case .checkUpdates: item(title, #selector(AppDelegate.checkForUpdates))
        case .about: item(title, #selector(AppDelegate.showAbout))
        case .quit: item(title, #selector(AppDelegate.quit), key: "q")
        case .connectionStatus, .layoutDate, .connectOnce, .displayMenu, .layersMenu, .positionMenu, .appearanceMenu,
             .keyboardMenu:
            info(title)
        }
    }

    private func displayEntries() -> [DisplayMenu.Item] {
        DisplayMenu.items(mode: settings.displayMode, showBaseGhost: settings.showBaseGhost)
    }

    private func displayMode(_ mode: DisplayMode, _ title: String) -> NSMenuItem {
        let menuItem = item(title, #selector(AppDelegate.setDisplayMode(_:)),
                            on: displayEntries().first { $0.kind == .mode(mode) }?.isOn)
        menuItem.representedObject = mode.rawValue
        return menuItem
    }

    private func baseGhost(_ title: String) -> NSMenuItem {
        let entry = displayEntries().first { $0.kind == .baseGhost }
        let menuItem = item(title, #selector(AppDelegate.toggleBaseGhost), on: entry?.isOn)
        menuItem.isEnabled = entry?.isEnabled ?? true
        return menuItem
    }

    private func showGhost() -> NSMenuItem {
        let show = item("Show Ghost", #selector(AppDelegate.toggleVisible), on: settings.ghostVisible)
        if let combo = settings.shortcuts[.toggleGhost] { show.title = "Show Ghost  (\(combo.title): tap toggles, hold peeks)" }
        return show
    }

    private func keyboardRow(_ id: MenuLayout.ItemID, _ title: String, _ items: [KeyboardMenu.Item]) -> NSMenuItem {
        let mapped: (KeyboardMenu.Action, Selector)? = switch id {
        case .reloadLayout: (.reload, #selector(AppDelegate.reloadLayout))
        case .pause: (.togglePause, #selector(AppDelegate.togglePause))
        case .hideWhenUnplugged: (.toggleHideWhenUnplugged, #selector(AppDelegate.toggleHideWhenUnplugged))
        case .liveKeys: (.unlockLive, #selector(AppDelegate.unlockLive))
        case .lockKeyboardOnQuit: (.toggleLockOnQuit, #selector(AppDelegate.toggleLockOnQuit))
        default: nil
        }
        guard let (action, selector) = mapped else { return info(title) }
        guard let entry = items.first(where: { $0.action == action }) else { return info(title) }
        let menuItem = item(entry.title + (action == .unlockLive ? shortcut(.unlockLive) : ""), selector, on: entry.isOn)
        menuItem.isEnabled = entry.isEnabled
        return menuItem
    }

    /// The nine places on the screen as a grid, like the screen itself.
    private func anchorGrid() -> NSMenuItem {
        let grid = NSMenuItem()
        let overlay = context.overlay
        grid.view = AnchorGridView(current: overlay.placement.menuAnchor) { anchor in overlay.setAnchor(anchor) }
        return grid
    }

    /// The screen the ghost sticks to. One that is disconnected stays chosen, so the ghost goes back to it when it returns.
    private func screenMenu(_ title: String) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let chosen = settings.screenID
        sub.addItem(item("Main Display", #selector(AppDelegate.setScreen(_:)), on: chosen == nil))
        sub.addItem(.separator())
        let screens = context.overlay.screens
        for screen in screens {
            let entry = item(screen.name, #selector(AppDelegate.setScreen(_:)), on: chosen == screen.id)
            entry.representedObject = screen.id
            sub.addItem(entry)
        }
        if let chosen, !screens.contains(where: { $0.id == chosen }) {
            let away = info("\(settings.screenName ?? "Chosen screen") (disconnected)")
            away.state = .on
            sub.addItem(away)
        }
        parent.submenu = sub
        return parent
    }

    private func colourModeMenu(_ title: String) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (mode, label) in KeyEffectMenu.colourModes {
            let entry = item(label, #selector(AppDelegate.setColourMode(_:)), on: settings.keyColorMode == mode)
            entry.representedObject = mode.rawValue
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    private func numberMenu(_ title: String, _ options: [(String, Double)], current: Double, action: Selector) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (label, value) in options {
            let entry = item(label, action, on: abs(current - value) < 0.01)
            entry.representedObject = value
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    // MARK: Helpers

    private func shortcut(_ action: HotkeyAction) -> String {
        settings.shortcuts[action].map { "  (\($0.title))" } ?? ""
    }

    private func info(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func item(_ title: String, _ action: Selector, on: Bool? = nil, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        if let on { item.state = on ? .on : .off }
        return item
    }
}
