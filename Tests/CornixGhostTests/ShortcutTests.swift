import Carbon.HIToolbox
import Foundation
import Testing
@testable import CornixGhost

@Suite struct ShortcutTests {
    @Test func titles() {
        #expect(Shortcut.hyper(kVK_ANSI_E, "E").title == "Hyper E")
        #expect(Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: Hyper.meh, keyName: "G").title == "Meh G")
        #expect(Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(controlKey | optionKey | cmdKey), keyName: "G").title == "⌃⌥⌘G")
        #expect(Shortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(shiftKey | cmdKey), keyName: "Space").title == "⇧⌘Space")
        #expect(Shortcut(keyCode: UInt32(kVK_F19), modifiers: 0, keyName: "F19").title == "F19")
    }

    @Test func onHyperKeepsTheKey() {
        let shortcut = Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(optionKey), keyName: "G")
        #expect(shortcut.onHyper == .hyper(kVK_ANSI_G, "G"))
    }

    /// Carbon identifies a hotkey by a number: 0 is not allowed, and two actions must not share one.
    @Test func hotkeyIDs() {
        let ids = HotkeyAction.allCases.map(\.hotkeyID)
        #expect(ids == Array(1...UInt32(HotkeyAction.allCases.count)))
    }

    @Test func everyActionButUnlockHasADefaultAndNoTwoShareOne() {
        let defaults = HotkeyAction.allCases.compactMap(\.defaultShortcut)
        #expect(defaults.count == HotkeyAction.allCases.count - 1)
        let pressed = Set(defaults.map { "\($0.keyCode)/\($0.modifiers)" })
        #expect(pressed.count == defaults.count)
        for action in HotkeyAction.allCases {
            #expect(!action.title.isEmpty)
            #expect(!action.detail.isEmpty)
        }
    }

    @Test func shortcutsAreSavedAndReadBack() throws {
        let shortcuts: [String: Shortcut] = ["toggleGhost": .hyper(kVK_ANSI_G, "G"), "sizeUp": Shortcut(keyCode: UInt32(kVK_F19), modifiers: 0, keyName: "F19")]
        let back = try JSONDecoder().decode([String: Shortcut].self, from: JSONEncoder().encode(shortcuts))
        #expect(back == shortcuts)
    }
}

@Suite struct LayerShortcutTests {
    @Test func layerActionsAreAppendedAfterTheExistingOnes() {
        let all = HotkeyAction.allCases
        #expect(Array(all.dropLast().suffix(3)) == [.nextLayer, .previousLayer, .baseLayer])
        #expect(HotkeyAction.nextDisplayMode.hotkeyID == 8)
    }

    @MainActor
    @Test func nextDisplayModeWrapsFromHud() {
        let name = "ShortcutTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = Settings(defaults: defaults)
        let actions = ShortcutActions(model: GhostModel(settings: settings), settings: settings,
                                      snapToPointer: {}, beginUnlock: {})
        settings.displayMode = .hud
        actions.perform(.nextDisplayMode, pressed: true)
        #expect(settings.displayMode == .fullLayout)
        for expected in DisplayMode.allCases.dropFirst() {
            actions.perform(.nextDisplayMode, pressed: true)
            #expect(settings.displayMode == expected)
        }
    }

    @Test func layerDefaultsAreHyperLK0() {
        #expect(HotkeyAction.nextLayer.defaultShortcut == .hyper(kVK_ANSI_L, "L"))
        #expect(HotkeyAction.previousLayer.defaultShortcut == .hyper(kVK_ANSI_K, "K"))
        #expect(HotkeyAction.baseLayer.defaultShortcut == .hyper(kVK_ANSI_0, "0"))
    }

    @Test func baseLayerIDUnchanged() {
        #expect(HotkeyAction.baseLayer.hotkeyID == 11)
        #expect(HotkeyAction.baseLayer.defaultShortcut == .hyper(kVK_ANSI_0, "0"))
    }

    @Test func baseLayerTitle() {
        #expect(HotkeyAction.baseLayer.title == "Reset layer")
        #expect(HotkeyAction.baseLayer.detail == "Clears the tracked layers and shows layer 0")
    }

    @Test func resetLayerMenuTitle() {
        #expect(MenuTitles.resetLayer == "Reset Layer")
    }
}

@Suite struct UnlockShortcutTests {
    @Test func unlockIsLastWithNoDefault() {
        #expect(HotkeyAction.allCases.last == .unlockLive)
        #expect(HotkeyAction.unlockLive.defaultShortcut == nil)
        #expect(HotkeyAction.baseLayer.hotkeyID == 11)
        #expect(HotkeyAction.unlockLive.title == "Unlock…")
    }
}

@Suite struct LayerNamesTests {
    @Test func trimsAndClears() {
        var names = LayerNames.setting("  Nav  ", forLayer: 2, in: [:])
        #expect(names == ["2": "Nav"])
        names = LayerNames.setting("   ", forLayer: 2, in: names)
        #expect(names.isEmpty)
    }
}
