/// Pure rules that tie the connection state to what the overlay and menu show.
enum GhostVisibility {
    /// Whether the panel is shown. Paused for Entropy is not unplugged. Never written back to `ghostVisible`.
    static func effective(ghostVisible: Bool, hideWhenUnplugged: Bool, connection: ConnectionState) -> Bool {
        ghostVisible && !(hideWhenUnplugged && connection == .notConnected)
    }

    /// Reload Layout needs a connected keyboard and no pause.
    static func reloadEnabled(_ connection: ConnectionState) -> Bool {
        connection == .usb || connection == .bluetooth
    }

    /// The first-launch hint: no layout at all and no keyboard connected (not connected, or paused for Entropy).
    static func showsPlaceholder(layout: VialLayout?, connection: ConnectionState) -> Bool {
        layout == nil && !reloadEnabled(connection)
    }

    static let placeholderText = "No layout yet — connect the keyboard once"

    /// The small badge under the layer name while paused; nil in every other state.
    static func pausedBadgeText(_ connection: ConnectionState) -> String? {
        switch connection {
        case .pausedForEntropy: "Paused — Entropy is open"
        case .pausedManually: "Paused"
        case .usb, .bluetooth, .notConnected: nil
        }
    }

    /// The Live keys menu item. Unlock… is offered only while connected, known locked (no lock owed) and not paused.
    static func liveMenuTitle(mode: LiveMode, connection: ConnectionState, lockPending: Bool = false) -> (title: String, enabled: Bool) {
        switch mode {
        case .live: ("Live keys: on", false)
        case .cached where reloadEnabled(connection) && !lockPending: ("Live keys: off — Unlock…", true)
        case .cached, .unlocking: ("Live keys: off", false)
        }
    }

    static func statusText(_ connection: ConnectionState) -> String {
        switch connection {
        case .usb: "Keyboard: USB"
        case .bluetooth: "Keyboard: Bluetooth"
        case .notConnected: "Keyboard: Not connected"
        case .pausedForEntropy: "Paused — Entropy is open"
        case .pausedManually: "Paused"
        }
    }
}
