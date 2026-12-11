/// What the Display submenu lists: the five modes, then the setting only the Light Show modes use.
enum DisplayMenu {
    struct Item: Equatable {
        enum Kind: Equatable { case mode(DisplayMode), baseGhost }
        let kind: Kind
        let title: String
        let isOn: Bool
        let isEnabled: Bool
    }

    static func items(mode: DisplayMode, showBaseGhost: Bool) -> [Item] {
        let modes = DisplayMode.allCases.map {
            Item(kind: .mode($0), title: $0.title, isOn: $0 == mode, isEnabled: true)
        }
        return modes + [
            Item(kind: .baseGhost, title: "Show base layer ghost", isOn: showBaseGhost, isEnabled: mode.usesBaseGhost),
        ]
    }
}
