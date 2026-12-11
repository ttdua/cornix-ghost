import Foundation

/// The keyboard section of the status menu as plain values, so its items can be tested without AppKit.
enum KeyboardMenu {
    enum Action: Equatable {
        case reload, togglePause, toggleHideWhenUnplugged, toggleLockOnQuit, unlockLive
    }

    struct Item: Equatable {
        var title: String
        var isEnabled = true
        /// Checkmark state; nil for items that have none.
        var isOn: Bool?
        /// Nil for information-only lines.
        var action: Action?
    }

    struct Input {
        var connection: ConnectionState
        var layoutDate: Date?
        var isManuallyPaused: Bool
        var hideWhenUnplugged: Bool
        var lockKeyboardOnQuit: Bool
        var liveMode: LiveMode
        var lockPending: Bool
    }

    /// Status, layout date (when cached), Reload Layout, Pause/Resume, Hide When Unplugged, Lock Keyboard on Quit, Live keys; nothing else.
    static func items(_ input: Input) -> [Item] {
        var items = [Item(title: GhostVisibility.statusText(input.connection), isEnabled: false)]
        if let date = input.layoutDate {
            items.append(Item(title: LayoutDateFormatter.text(for: date), isEnabled: false))
        }
        items.append(Item(title: MenuTitles.reloadLayout, isEnabled: GhostVisibility.reloadEnabled(input.connection), action: .reload))
        items.append(Item(title: input.isManuallyPaused ? MenuTitles.resume : MenuTitles.pause, action: .togglePause))
        items.append(Item(title: MenuTitles.hideWhenUnplugged, isOn: input.hideWhenUnplugged, action: .toggleHideWhenUnplugged))
        items.append(Item(title: MenuTitles.lockKeyboardOnQuit, isOn: input.lockKeyboardOnQuit, action: .toggleLockOnQuit))
        let live = GhostVisibility.liveMenuTitle(mode: input.liveMode, connection: input.connection,
                                                 lockPending: input.lockPending)
        items.append(Item(title: live.title, isEnabled: live.enabled, action: .unlockLive))
        return items
    }
}
