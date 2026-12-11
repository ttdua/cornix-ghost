import Testing
@testable import CornixGhost

@Suite struct MenuLayoutTests {
    private typealias Entry = MenuLayout.Entry
    private typealias ItemID = MenuLayout.ItemID

    private func isSeparator(_ entry: Entry) -> Bool {
        if case .separator = entry { return true }
        return false
    }

    private func isInfo(_ entry: Entry) -> Bool {
        if case .info = entry { return true }
        return false
    }

    /// Titles of the rows that carry text, separators skipped.
    private func titles(_ entries: [Entry]) -> [String] {
        entries.compactMap(\.title)
    }

    private func children(of entries: [Entry], _ title: String) -> [Entry] {
        for entry in entries {
            if case .submenu(let entryTitle, _, _, let children) = entry, entryTitle == title { return children }
        }
        Issue.record("\(title) is not a submenu")
        return []
    }

    /// Every row in the tree, submenu children included, separators excluded.
    private func allRows(_ entries: [Entry]) -> [Entry] {
        entries.flatMap { entry -> [Entry] in
            switch entry {
            case .separator: []
            case .info, .item: [entry]
            case .submenu(_, _, _, let children): [entry] + allRows(children)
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

    @Test func separatorsCarryNoText() {
        let separators = MenuLayout.topLevel(hasLayout: false).filter(isSeparator)
        #expect(separators.count == 2)
        #expect(separators.allSatisfy { $0.title == nil && $0.purpose == nil && $0.id == nil })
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
        let rows = allRows(MenuLayout.topLevel(hasLayout: true))
        #expect(!rows.isEmpty)
        for row in rows {
            let purpose = row.purpose ?? ""
            #expect(!purpose.trimmingCharacters(in: .whitespaces).isEmpty, "\(row.title ?? "?") has no purpose")
            #expect(!purpose.contains("\n"), "\(row.title ?? "?") purpose spans lines")
        }
    }

    @Test func noDeveloperWording() {
        let forbidden = ["fixture", "spike", "test", "hex", "debug", "0x"]
        for row in allRows(MenuLayout.topLevel(hasLayout: false)) {
            let text = "\(row.title ?? "") \(row.purpose ?? "")".lowercased()
            for word in forbidden {
                #expect(!text.contains(word), "\(row.title ?? "?") mentions \(word)")
            }
        }
    }

    @Test func connectOnceLine() {
        #expect(MenuLayout.connectOnceLine == "Connect the keyboard once to load its layout")
        #expect(titles(MenuLayout.topLevel(hasLayout: false)).contains(MenuLayout.connectOnceLine))
        #expect(!titles(MenuLayout.topLevel(hasLayout: true)).contains(MenuLayout.connectOnceLine))
    }

    @Test func statusLinesAreDisabledInfo() {
        let withoutLayout = MenuLayout.topLevel(hasLayout: false).filter(isInfo).compactMap(\.id)
        #expect(withoutLayout == [.connectionStatus, .connectOnce])
        let withLayout = MenuLayout.topLevel(hasLayout: true).filter(isInfo).compactMap(\.id)
        #expect(withLayout == [.connectionStatus, .layoutDate])
    }

    @Test func onlyStatusLinesAreInfo() {
        let entries = MenuLayout.topLevel(hasLayout: true)
        let infoRows = allRows(entries).filter(isInfo)
        #expect(infoRows.count == 2)
        #expect(allRows(entries).filter { !isInfo($0) }.allSatisfy { $0.id != nil })
    }

    @Test func idsAreUniqueAndPresent() {
        let rows = allRows(MenuLayout.topLevel(hasLayout: true))
        let ids = rows.compactMap(\.id)
        #expect(ids.count == rows.count)
        #expect(Set(ids).count == ids.count)
    }

    @Test func displayIDs() {
        let ids = children(of: MenuLayout.topLevel(hasLayout: true), "Display").compactMap(\.id)
        #expect(ids == DisplayMode.allCases.map { ItemID.display($0) } + [.baseGhost])
    }

    @Test func launchAtLoginOnlyFromAppBundle() {
        #expect(MenuLayout.showsLaunchAtLogin(bundleExtension: "app"))
        #expect(!MenuLayout.showsLaunchAtLogin(bundleExtension: ""))
    }
}
