/// What the Display submenu lists: the five modes, then the two settings that only some modes use.
enum DisplayMenu {
    struct Item: Equatable {
        enum Kind: Equatable { case mode(DisplayMode), baseGhost, dim }
        let kind: Kind
        let title: String
        let isOn: Bool
        let isEnabled: Bool
    }

    static func items(mode: DisplayMode, showBaseGhost: Bool, dimOnBase: Bool) -> [Item] {
        let modes = DisplayMode.allCases.map {
            Item(kind: .mode($0), title: $0.title, isOn: $0 == mode, isEnabled: true)
        }
        return modes + [
            Item(kind: .baseGhost, title: "Show base layer ghost", isOn: showBaseGhost, isEnabled: mode.usesBaseGhost),
            Item(kind: .dim, title: "Dim on base layer", isOn: dimOnBase, isEnabled: mode.usesDim),
        ]
    }
}
