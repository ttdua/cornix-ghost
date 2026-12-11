import Testing
@testable import CornixGhost

@Suite struct DisplayMenuTests {
    private func modeItems(_ items: [DisplayMenu.Item]) -> [DisplayMenu.Item] {
        items.filter { if case .mode = $0.kind { return true } else { return false } }
    }

    @Test func modeListAndChecked() {
        for current in DisplayMode.allCases {
            let items = DisplayMenu.items(mode: current, showBaseGhost: false, dimOnBase: true)
            let modes = modeItems(items)
            #expect(modes.map(\.kind) == DisplayMode.allCases.map { .mode($0) })
            #expect(modes.map(\.title) == DisplayMode.allCases.map(\.title))
            #expect(modes.map(\.isOn) == DisplayMode.allCases.map { $0 == current })
            #expect(modes.allSatisfy { $0.isEnabled })
        }
    }

    @Test func enablementPerMode() throws {
        for mode in DisplayMode.allCases {
            let items = DisplayMenu.items(mode: mode, showBaseGhost: true, dimOnBase: false)
            let ghost = try #require(items.first { $0.kind == .baseGhost })
            let dim = try #require(items.first { $0.kind == .dim })
            #expect(ghost.title == "Show base layer ghost")
            #expect(dim.title == "Dim on base layer")
            #expect(ghost.isOn && !dim.isOn)
            #expect(ghost.isEnabled == mode.usesBaseGhost)
            #expect(dim.isEnabled == mode.usesDim)
        }
    }

    @Test func menuHasOnlyAllowedItems() {
        let items = DisplayMenu.items(mode: .hud, showBaseGhost: false, dimOnBase: false)
        #expect(items.count == 7)
        #expect(items.suffix(2).map(\.kind) == [.baseGhost, .dim])
    }
}
