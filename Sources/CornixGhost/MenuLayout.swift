/// The status menu's structure as plain values. Each entry carries a one-line purpose; no AppKit here.
enum MenuLayout {
    struct Entry {
        let title: String
        let purpose: String
        let kind: Kind
    }

    enum Kind {
        case item(id: String)
        case submenu(children: [Entry])
        case separator
    }

    static let connectOnceLine = "Connect the keyboard once to load its layout"

    /// Status lines, Show Ghost and Reset Layer, the submenus, Shortcuts…, app items; the Layout line is the
    /// cached layout's date, or the connect-once line while no layout is cached.
    static func topLevel(hasLayout: Bool) -> [Entry] {
        let layoutLine = hasLayout
            ? Entry(title: "Layout date", purpose: "When the keyboard's layout was last read", kind: .item(id: "layoutDate"))
            : Entry(title: connectOnceLine, purpose: "Shows that the keyboard must be connected once before its layout is known",
                    kind: .item(id: "connectOnce"))
        return [
            Entry(title: "Connection status", purpose: "Whether the keyboard is connected and how", kind: .item(id: "connection")),
            layoutLine,
            Entry(title: "Show Ghost", purpose: "Shows or hides the ghost overlay; hold the shortcut to peek", kind: .item(id: "showGhost")),
            Entry(title: MenuTitles.resetLayer, purpose: "Switches the overlay back to the base layer", kind: .item(id: "resetLayer")),
            Entry(title: "", purpose: "", kind: .separator),
            Entry(title: "Display", purpose: "Chooses what the overlay draws", kind: .submenu(children: displayEntries())),
            Entry(title: "Layers", purpose: "Moves between layers and names them", kind: .submenu(children: layerEntries())),
            Entry(title: "Position", purpose: "Places the ghost on the screen", kind: .submenu(children: positionEntries())),
            Entry(title: "Appearance", purpose: "Sets how the ghost looks", kind: .submenu(children: appearanceEntries())),
            Entry(title: "Keyboard", purpose: "Reads, pauses and locks the keyboard", kind: .submenu(children: keyboardEntries())),
            Entry(title: "", purpose: "", kind: .separator),
            Entry(title: "Shortcuts…", purpose: "Lists and changes the keyboard shortcuts", kind: .item(id: "shortcuts")),
            Entry(title: "Launch at Login", purpose: "Starts \(AppInfo.name) when you log in", kind: .item(id: "launchAtLogin")),
            Entry(title: "Check for Updates…", purpose: "Opens the project's Releases page in the browser", kind: .item(id: "checkUpdates")),
            Entry(title: "About \(AppInfo.name)", purpose: "Shows the version, project link and licence notices", kind: .item(id: "about")),
            Entry(title: "Quit \(AppInfo.name)", purpose: "Quits the app", kind: .item(id: "quit")),
        ]
    }

    /// The five modes and the base-layer ghost, titles from `DisplayMenu`.
    private static func displayEntries() -> [Entry] {
        DisplayMenu.items(mode: DisplayMode.fallback, showBaseGhost: false).map { item in
            let purpose: String
            switch item.kind {
            case .mode(.fullLayout): purpose = "Draws the whole layout on the overlay"
            case .mode(.onlyOffBase): purpose = "Shows only the keys that differ from the base layer"
            case .mode(.lightShow): purpose = "Lights pressed keys on the base layer"
            case .mode(.lightShowLayers): purpose = "Lights pressed keys and shows keys on other layers"
            case .mode(.hud): purpose = "Shows only the active layer's name in a small pill"
            case .baseGhost: purpose = "Keeps a faint base-layer ghost behind the Light Show modes"
            }
            let id: String
            switch item.kind {
            case .mode(let mode): id = "display.\(mode.rawValue)"
            case .baseGhost: id = "display.baseGhost"
            }
            return Entry(title: item.title, purpose: purpose, kind: .item(id: id))
        }
    }

    private static func layerEntries() -> [Entry] {
        [
            Entry(title: "Next Layer", purpose: "Moves the overlay to the next layer", kind: .item(id: "nextLayer")),
            Entry(title: "Previous Layer", purpose: "Moves the overlay to the previous layer", kind: .item(id: "previousLayer")),
            Entry(title: "Layer Names…", purpose: "Gives each layer a name shown in the overlay", kind: .item(id: "layerNames")),
        ]
    }

    private static func positionEntries() -> [Entry] {
        [
            Entry(title: "Edit Position…", purpose: "Lets you drag the ghost to a new spot", kind: .item(id: "editPosition")),
            Entry(title: "Move to Pointer", purpose: "Moves the ghost under the mouse pointer", kind: .item(id: "moveToPointer")),
            Entry(title: "Anchor Grid", purpose: "Picks the corner, edge or centre the ghost sticks to", kind: .item(id: "anchorGrid")),
            Entry(title: "Screen", purpose: "Chooses the display the ghost sticks to", kind: .item(id: "screen")),
            Entry(title: "Reset Position", purpose: "Puts the ghost back at its default spot", kind: .item(id: "resetPosition")),
        ]
    }

    private static func appearanceEntries() -> [Entry] {
        [
            Entry(title: "Opacity", purpose: "How see-through the overlay is", kind: .item(id: "opacity")),
            Entry(title: "Size", purpose: "How large the overlay is drawn", kind: .item(id: "size")),
            Entry(title: "Ripples", purpose: "Shows a ripple when a key is pressed", kind: .item(id: "ripples")),
            Entry(title: "Colour Mode", purpose: "Chooses how keys are coloured", kind: .item(id: "colourMode")),
        ]
    }

    private static func keyboardEntries() -> [Entry] {
        [
            Entry(title: MenuTitles.reloadLayout, purpose: "Reads the keyboard's layout again", kind: .item(id: "reloadLayout")),
            Entry(title: "Pause", purpose: "Stops updating the overlay until resumed", kind: .item(id: "pause")),
            Entry(title: MenuTitles.hideWhenUnplugged, purpose: "Hides the ghost when the keyboard is unplugged", kind: .item(id: "hideWhenUnplugged")),
            Entry(title: "Live keys", purpose: "Shows key presses live after a one-time unlock; optional", kind: .item(id: "liveKeys")),
            Entry(title: MenuTitles.lockKeyboardOnQuit, purpose: "Locks the keyboard again when the app quits", kind: .item(id: "lockKeyboardOnQuit")),
        ]
    }
}
