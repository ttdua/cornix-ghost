import Foundation
import Testing
@testable import CornixGhost

@Suite struct LiveMenuTests {
    private let off = "Live keys: off"
    private let unlock = "Live keys: off — Unlock…"

    private func title(_ mode: LiveMode, _ connection: ConnectionState, lockPending: Bool = false) -> (String, Bool) {
        let result = GhostVisibility.liveMenuTitle(mode: mode, connection: connection, lockPending: lockPending)
        return (result.title, result.enabled)
    }

    @Test func lockedMenuOffersUnlock() {
        #expect(title(.cached, .usb) == (unlock, true))
        #expect(title(.cached, .bluetooth) == (unlock, true))
    }

    @Test func liveMenuIsOnAndDisabled() {
        #expect(title(.live, .usb, lockPending: true) == ("Live keys: on", false))
    }

    @Test func pausedOrNotConnectedIsDisabled() {
        for connection: ConnectionState in [.pausedManually, .pausedForEntropy, .notConnected] {
            #expect(title(.cached, connection) == (off, false))
        }
    }

    @Test func unlockingIsDisabled() {
        #expect(title(.unlocking(keys: [], remaining: 3), .usb) == (off, false))
    }

    /// After a failed poll the keyboard may still be unlocked and the session ignores Unlock….
    @Test func pendingLockDisablesUnlock() {
        #expect(title(.cached, .usb, lockPending: true) == (off, false))
    }

    // MARK: No device UI

    private func input(_ connection: ConnectionState = .usb, date: Date? = Date(timeIntervalSince1970: 0),
                       paused: Bool = false, mode: LiveMode = .cached) -> KeyboardMenu.Input {
        KeyboardMenu.Input(connection: connection, layoutDate: date, isManuallyPaused: paused, hideWhenUnplugged: true,
                           lockKeyboardOnQuit: false, liveMode: mode, lockPending: false)
    }

    @Test func keyboardItemsAreExactlyTheAllowedOnes() throws {
        let items = KeyboardMenu.items(input())
        try #require(items.count == 7)
        #expect(items.map(\.title) == [
            "Keyboard: USB", LayoutDateFormatter.text(for: Date(timeIntervalSince1970: 0)), "Reload Layout", "Pause",
            "Hide When Unplugged", "Lock Keyboard on Quit", unlock,
        ])
        #expect(items.map(\.action) == [nil, nil, .reload, .togglePause, .toggleHideWhenUnplugged, .toggleLockOnQuit, .unlockLive])
        #expect(items[4].isOn == true)
        #expect(items[5].isOn == false)
        #expect(items[0].isEnabled == false && items[1].isEnabled == false)
    }

    @Test func noLayoutDateWithoutCache() {
        #expect(KeyboardMenu.items(input(date: nil)).map(\.title) == [
            "Keyboard: USB", "Reload Layout", "Pause", "Hide When Unplugged", "Lock Keyboard on Quit", unlock,
        ])
    }

    @Test func pausedMenuShowsResumeAndDisablesLiveAndReload() {
        let items = KeyboardMenu.items(input(.pausedManually, paused: true))
        #expect(items.first { $0.action == .togglePause }?.title == "Resume")
        #expect(items.first { $0.action == .reload }?.isEnabled == false)
        let live = items.first { $0.action == .unlockLive }
        #expect(live?.title == off && live?.isEnabled == false)
    }

    // MARK: Unlock hotkey

    private final class Calls { var unlock = 0; var snap = 0 }

    @MainActor
    private func actions() -> (ShortcutActions, Calls, GhostModel, Settings) {
        let name = "LiveMenuTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        let settings = Settings(defaults: defaults)
        let model = GhostModel(settings: settings)
        let calls = Calls()
        let actions = ShortcutActions(model: model, settings: settings, snapToPointer: { calls.snap += 1 },
                                      beginUnlock: { calls.unlock += 1 })
        return (actions, calls, model, settings)
    }

    @MainActor
    @Test func unlockHotkeyStartsTheFlowOnPress() {
        let (actions, calls, _, _) = actions()
        actions.perform(.unlockLive, pressed: true)
        actions.perform(.unlockLive, pressed: false)
        #expect(calls.unlock == 1)
    }

    @MainActor
    @Test func otherActionsStillDispatch() {
        let (actions, calls, model, settings) = actions()
        model.layout = GhostModelLiveTests.layout()
        actions.perform(.snapToPointer, pressed: true)
        actions.perform(.editPosition, pressed: true)
        actions.perform(.opacityDown, pressed: true)
        #expect(calls.snap == 1 && model.isEditing && abs(settings.opacity - 0.75) < 0.001)
        #expect(calls.unlock == 0)
    }

    @MainActor
    @Test func toggleGhostTapTogglesAndHoldPeeks() {
        let (actions, _, model, settings) = actions()
        actions.perform(.toggleGhost, pressed: true)
        #expect(model.isPeeking)
        actions.perform(.toggleGhost, pressed: false)
        #expect(!model.isPeeking && settings.ghostVisible == false)
    }
}
