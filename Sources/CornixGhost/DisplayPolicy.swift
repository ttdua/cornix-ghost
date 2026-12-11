/// Decides how much of the key board (the cap layer) is drawn. Pure, so every mode is a table in tests.
enum DisplayPolicy {
    struct Input: Equatable {
        let mode: DisplayMode
        /// The shown layer is the base layer (layer 0).
        let onBase: Bool
        /// Any key is held now; a fading tail does not count.
        let anyKeyHeld: Bool
        /// The show/hide hotkey is held.
        let peeking: Bool
        let editing: Bool
        let showBaseGhost: Bool
        let dimOnBase: Bool
    }

    /// Cap-layer opacity change duration, in seconds.
    static let fadeDuration = 0.25

    /// Whether the board is drawn at all. HUD draws only the pill, except while peeking.
    static func showsBoard(mode: DisplayMode, peeking: Bool, editing: Bool) -> Bool {
        mode != .hud || peeking
    }

    /// Opacity of the cap layer, 0 when the board is hidden.
    static func capLevel(_ input: Input) -> Double {
        guard showsBoard(mode: input.mode, peeking: input.peeking, editing: input.editing) else { return 0 }
        if input.peeking || input.editing { return 1 }
        switch input.mode {
        case .fullLayout:
            if !input.onBase || input.anyKeyHeld { return 1 }
            return input.dimOnBase ? dimmedLevel : 1
        case .onlyOffBase:
            return input.onBase ? 0 : 1
        case .lightShow:
            return input.showBaseGhost ? baseGhostLevel : 0
        case .lightShowLayers:
            if input.onBase { return input.showBaseGhost ? baseGhostLevel : 0 }
            return offBaseGhostLevel
        case .hud:
            return 0
        }
    }

    private static let dimmedLevel = 0.25
    private static let baseGhostLevel = 0.12
    private static let offBaseGhostLevel = 0.3
}
