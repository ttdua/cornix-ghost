import Testing
@testable import CornixGhost

@Suite struct MenuLayoutTests {
    private typealias Entry = MenuLayout.Entry

    private func isSeparator(_ entry: Entry) -> Bool {
        if case .separator = entry.kind { return true }
        return false
    }

    /// Titles of the entries that are items, skipping separators.
    private func titles(_ entries: [Entry]) -> [String] {
        entries.filter { !isSeparator($0) }.map(\.title)
    }

    private func children(of entries: [Entry], _ title: String) -> [Entry] {
        guard let entry = entries.first(where: { $0.title == title }),
              case .submenu(let children) = entry.kind else {
            Issue.record("\(title) is not a submenu")
            return []
        }
        return children
    }

    /// Every item in the tree, submenu children included, separators excluded.
    private func allItems(_ entries: [Entry]) -> [Entry] {
        entries.flatMap { entry -> [Entry] in
            switch entry.kind {
            case .separator: []
            case .item: [entry]
            case .submenu(let children): [entry] + allItems(children)
            }
        }
    }

    @Test func topLevelOrder() {
        let expected = [
            "Connection status", "Layout date", "Show Ghost", "Reset Layer",
            "Display", "Layers", "Position", "Appearance", "Keyboard",
            "Shortcuts…", "Launch at Login", "Check for Updates…", "About Cornix Ghost", "Quit Cornix Ghost",
        ]
        #expect(titles(MenuLayout.topLevel(hasLayout: true)) == expected)
    }

    @Test func topLevelSeparators() {
        let entries = MenuLayout.topLevel(hasLayout: true)
        let separatorsAfter = entries.indices.dropFirst().filter { isSeparator(entries[$0]) }.map { entries[$0 - 1].title }
        #expect(separatorsAfter == ["Reset Layer", "Keyboard"])
    }

    @Test func submenuContents() {
        let entries = MenuLayout.topLevel(hasLayout: true)
        #expect(titles(children(of: entries, "Display")) == [
            "Full Layout", "Only Off the Base Layer", "Light Show", "Light Show + Off-Base Layers",
            "HUD (Layer Name Only)", "Show base layer ghost",
        ])
        #expect(titles(children(of: entries, "Layers")) == ["Next Layer", "Previous Layer", "Layer Names…"])
        #expect(titles(children(of: entries, "Position")) == [
            "Edit Position…", "Move to Pointer", "Anchor Grid", "Screen", "Reset Position",
        ])
        #expect(titles(children(of: entries, "Appearance")) == ["Opacity", "Size", "Ripples", "Colour Mode"])
        #expect(titles(children(of: entries, "Keyboard")) == [
            "Reload Layout", "Pause", "Hide When Unplugged", "Live keys", "Lock Keyboard on Quit",
        ])
    }

    @Test func everyItemHasPurpose() {
        let items = allItems(MenuLayout.topLevel(hasLayout: true))
        #expect(!items.isEmpty)
        for item in items {
            #expect(!item.purpose.trimmingCharacters(in: .whitespaces).isEmpty, "\(item.title) has no purpose")
            #expect(!item.purpose.contains("\n"), "\(item.title) purpose spans lines")
        }
    }

    @Test func noDeveloperWording() {
        let forbidden = ["fixture", "spike", "test", "hex"]
        let entries = MenuLayout.topLevel(hasLayout: false)
        for item in allItems(entries) {
            let text = "\(item.title) \(item.purpose)".lowercased()
            for word in forbidden {
                #expect(!text.contains(word), "\(item.title) mentions \(word)")
            }
        }
    }

    @Test func connectOnceLine() {
        #expect(MenuLayout.connectOnceLine == "Connect the keyboard once to load its layout")
        #expect(titles(MenuLayout.topLevel(hasLayout: false)).contains(MenuLayout.connectOnceLine))
        #expect(!titles(MenuLayout.topLevel(hasLayout: true)).contains(MenuLayout.connectOnceLine))
    }
}
