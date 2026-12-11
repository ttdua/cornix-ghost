/// Decides how much of the key board (the cap layer) is drawn. Pure, so every mode is a table in tests.
enum DisplayPolicy {
    struct Input: Equatable {
        let mode: DisplayMode
        /// The shown layer is the base layer (layer 0).
        let onBase: Bool
        /// The show/hide hotkey is held.
        let peeking: Bool
        let editing: Bool
        let showBaseGhost: Bool
    }

    /// Cap-layer opacity change duration, in seconds.
    static let fadeDuration = 0.25

    /// Whether the board is drawn at all. HUD draws only the pill, except while peeking.
    static func showsBoard(mode: DisplayMode, peeking: Bool) -> Bool {
        mode != .hud || peeking
    }

    /// Opacity of the cap layer: 0 or 1 (a pressed key draws its own cap regardless). 0 when the board is hidden.
    static func capLevel(_ input: Input) -> Double {
        guard showsBoard(mode: input.mode, peeking: input.peeking) else { return 0 }
        if input.peeking || input.editing { return 1 }
        switch input.mode {
        case .fullLayout:
            return 1
        case .onlyOffBase:
            return input.onBase ? 0 : 1
        case .lightShow:
            return input.showBaseGhost ? 1 : 0
        case .lightShowLayers:
            if input.onBase { return input.showBaseGhost ? 1 : 0 }
            return 1
        case .hud:
            return 0
        }
    }
}
