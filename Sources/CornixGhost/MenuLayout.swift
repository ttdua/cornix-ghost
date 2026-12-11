/// The status menu's structure as plain values. Each row carries a one-line purpose; no AppKit here.
enum MenuLayout {
    /// Stable identity of an actionable row, for the renderer and the verify checklist.
    enum ItemID: Hashable {
        case connectionStatus, layoutDate, connectOnce
        case showGhost, resetLayer
        case displayMenu, layersMenu, positionMenu, appearanceMenu, keyboardMenu
        case display(DisplayMode), baseGhost
        case nextLayer, previousLayer, layerNames
        case editPosition, moveToPointer, anchorGrid, screen, resetPosition
        case opacity, size, ripples, colourMode
        case reloadLayout, pause, hideWhenUnplugged, liveKeys, lockKeyboardOnQuit
        case shortcuts, launchAtLogin, checkUpdates, about, quit
    }

    enum Entry: Equatable {
        /// A disabled status line; `id` names it, the text is shown as is.
        case info(id: ItemID, title: String, purpose: String)
        /// A clickable row with an action.
        case item(id: ItemID, title: String, purpose: String)
        case submenu(title: String, purpose: String, id: ItemID, children: [Entry])
        /// A visual divider; carries no text.
        case separator

        var title: String? {
            switch self {
            case .info(_, let title, _), .item(_, let title, _), .submenu(let title, _, _, _): title
            case .separator: nil
            }
        }

        var purpose: String? {
            switch self {
            case .info(_, _, let purpose), .item(_, _, let purpose), .submenu(_, let purpose, _, _): purpose
            case .separator: nil
            }
        }

        var id: ItemID? {
            switch self {
            case .info(let id, _, _), .item(let id, _, _), .submenu(_, _, let id, _): id
            case .separator: nil
            }
        }
    }

    static let connectOnceLine = MenuTitles.connectOnce

    /// Launch at Login needs a registered app bundle, so it is offered only when running from a `.app`.
    static func showsLaunchAtLogin(bundleExtension: String) -> Bool { bundleExtension == "app" }

    /// Status lines, Show Ghost and Reset Layer, the submenus, Shortcuts…, app items; the second line is the
    /// cached layout's date, or the connect-once line while no layout is cached.
    static func topLevel(hasLayout: Bool) -> [Entry] {
        let layoutLine: Entry = hasLayout
            ? .info(id: .layoutDate, title: MenuTitles.layoutDate, purpose: "When the keyboard's layout was last read")
            : .info(id: .connectOnce, title: connectOnceLine,
                    purpose: "Shows that the keyboard must be connected once before its layout is known")
        return [
            .info(id: .connectionStatus, title: MenuTitles.connectionStatus, purpose: "Whether the keyboard is connected and how"),
            layoutLine,
            .item(id: .showGhost, title: "Show Ghost", purpose: "Shows or hides the ghost overlay; hold the shortcut to peek"),
            .item(id: .resetLayer, title: MenuTitles.resetLayer, purpose: "Switches the overlay back to the base layer"),
            .separator,
            .submenu(title: "Display", purpose: "Chooses what the overlay draws", id: .displayMenu, children: displayEntries()),
            .submenu(title: "Layers", purpose: "Moves between layers and names them", id: .layersMenu, children: layerEntries()),
            .submenu(title: "Position", purpose: "Places the ghost on the screen", id: .positionMenu, children: positionEntries()),
            .submenu(title: "Appearance", purpose: "Sets how the ghost looks", id: .appearanceMenu, children: appearanceEntries()),
            .submenu(title: "Keyboard", purpose: "Reads, pauses and locks the keyboard", id: .keyboardMenu, children: keyboardEntries()),
            .separator,
            .item(id: .shortcuts, title: "Shortcuts…", purpose: "Lists and changes the keyboard shortcuts"),
            .item(id: .launchAtLogin, title: "Launch at Login", purpose: "Starts \(AppInfo.name) when you log in"),
            .item(id: .checkUpdates, title: "Check for Updates…", purpose: "Opens the project's Releases page in the browser"),
            .item(id: .about, title: "About \(AppInfo.name)", purpose: "Shows the version, project link and licence notices"),
            .item(id: .quit, title: "Quit \(AppInfo.name)", purpose: "Quits the app"),
        ]
    }

    /// The five modes and the base-layer ghost; titles from `DisplayMenu`.
    private static func displayEntries() -> [Entry] {
        let modes = DisplayMode.allCases.map { mode in
            Entry.item(id: .display(mode), title: mode.title, purpose: displayPurpose(mode))
        }
        return modes + [
            .item(id: .baseGhost, title: MenuTitles.baseGhost, purpose: "Keeps a faint base-layer ghost behind the Light Show modes"),
        ]
    }

    private static func displayPurpose(_ mode: DisplayMode) -> String {
        switch mode {
        case .fullLayout: "Draws the whole layout on the overlay"
        case .onlyOffBase: "Shows only the keys that differ from the base layer"
        case .lightShow: "Lights pressed keys on the base layer"
        case .lightShowLayers: "Lights pressed keys and shows keys on other layers"
        case .hud: "Shows only the active layer's name in a small pill"
        }
    }

    private static func layerEntries() -> [Entry] {
        [
            .item(id: .nextLayer, title: "Next Layer", purpose: "Moves the overlay to the next layer"),
            .item(id: .previousLayer, title: "Previous Layer", purpose: "Moves the overlay to the previous layer"),
            .item(id: .layerNames, title: "Layer Names…", purpose: "Gives each layer a name shown in the overlay"),
        ]
    }

    private static func positionEntries() -> [Entry] {
        [
            .item(id: .editPosition, title: "Edit Position…", purpose: "Lets you drag the ghost to a new spot"),
            .item(id: .moveToPointer, title: "Move to Pointer", purpose: "Moves the ghost under the mouse pointer"),
            .item(id: .anchorGrid, title: MenuTitles.anchorGrid, purpose: "Picks the corner, edge or centre the ghost sticks to"),
            .item(id: .screen, title: "Screen", purpose: "Chooses the display the ghost sticks to"),
            .item(id: .resetPosition, title: "Reset Position", purpose: "Puts the ghost back at its default spot"),
        ]
    }

    private static func appearanceEntries() -> [Entry] {
        [
            .item(id: .opacity, title: "Opacity", purpose: "How see-through the overlay is"),
            .item(id: .size, title: "Size", purpose: "How large the overlay is drawn"),
            .item(id: .ripples, title: "Ripples", purpose: "Shows a ripple when a key is pressed"),
            .item(id: .colourMode, title: "Colour Mode", purpose: "Chooses how keys are coloured"),
        ]
    }

    private static func keyboardEntries() -> [Entry] {
        [
            .item(id: .reloadLayout, title: MenuTitles.reloadLayout, purpose: "Reads the keyboard's layout again"),
            .item(id: .pause, title: MenuTitles.pause, purpose: "Stops updating the overlay until resumed"),
            .item(id: .hideWhenUnplugged, title: MenuTitles.hideWhenUnplugged, purpose: "Hides the ghost when the keyboard is unplugged"),
            .item(id: .liveKeys, title: MenuTitles.liveKeys, purpose: "Shows key presses live after a one-time unlock; optional"),
            .item(id: .lockKeyboardOnQuit, title: MenuTitles.lockKeyboardOnQuit, purpose: "Locks the keyboard again when the app quits"),
        ]
    }
}
