import Carbon.HIToolbox
import XCTest
@testable import CornixGhost

final class ShortcutTests: XCTestCase {
    func testTitles() {
        XCTAssertEqual(Shortcut.hyper(kVK_ANSI_E, "E").title, "Hyper E")
        XCTAssertEqual(Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: Hyper.meh, keyName: "G").title, "Meh G")
        XCTAssertEqual(Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(controlKey | optionKey | cmdKey), keyName: "G").title, "⌃⌥⌘G")
        XCTAssertEqual(Shortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(shiftKey | cmdKey), keyName: "Space").title, "⇧⌘Space")
        XCTAssertEqual(Shortcut(keyCode: UInt32(kVK_F19), modifiers: 0, keyName: "F19").title, "F19")
    }

    func testOnHyperKeepsTheKey() {
        let shortcut = Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(optionKey), keyName: "G")
        XCTAssertEqual(shortcut.onHyper, .hyper(kVK_ANSI_G, "G"))
    }

    /// Carbon identifies a hotkey by a number: 0 is not allowed, and two actions must not share one.
    func testHotkeyIDs() {
        let ids = HotkeyAction.allCases.map(\.hotkeyID)
        XCTAssertEqual(ids, Array(1...UInt32(HotkeyAction.allCases.count)))
    }

    func testEveryActionHasADefaultAndNoTwoShareOne() {
        let defaults = HotkeyAction.allCases.compactMap(\.defaultShortcut)
        XCTAssertEqual(defaults.count, HotkeyAction.allCases.count)
        let pressed = Set(defaults.map { "\($0.keyCode)/\($0.modifiers)" })
        XCTAssertEqual(pressed.count, defaults.count)
        for action in HotkeyAction.allCases {
            XCTAssertFalse(action.title.isEmpty)
            XCTAssertFalse(action.detail.isEmpty)
        }
    }

    func testShortcutsAreSavedAndReadBack() throws {
        let shortcuts: [String: Shortcut] = ["toggleGhost": .hyper(kVK_ANSI_G, "G"), "sizeUp": Shortcut(keyCode: UInt32(kVK_F19), modifiers: 0, keyName: "F19")]
        let back = try JSONDecoder().decode([String: Shortcut].self, from: JSONEncoder().encode(shortcuts))
        XCTAssertEqual(back, shortcuts)
    }

    func testOldPresetsStillResolve() {
        XCTAssertEqual(HotkeyPreset.controlOptionCommandG.shortcut, HotkeyAction.toggleGhost.defaultShortcut)
        XCTAssertEqual(HotkeyPreset(rawValue: "hyperG")?.shortcut?.title, "Hyper G")
        XCTAssertEqual(HotkeyPreset(rawValue: "f19")?.shortcut?.modifiers, 0)
        XCTAssertNil(HotkeyPreset.off.shortcut)
        XCTAssertNil(HotkeyPreset(rawValue: "somethingElse"))
    }
}
