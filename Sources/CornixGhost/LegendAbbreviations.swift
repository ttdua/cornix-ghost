/// Short forms of legends too long for a key cap at the smallest scale; see `LegendFit`.
enum LegendAbbreviations {
    /// Measured on the fixture (every layer, unit 20, scale 0.6): 5 legends overflow even after shrinking:
    /// `⇧⌘4`, `⇧⌘5`, `⇧⌥←`, `⇧⌥→`, `⌃⌘␣`. None has a short form, so they truncate.
    /// The entries below cover long plain-text names from `KeyIcon.label`, longer than 7 characters.
    private static let table: [String: String] = [
        "Brightness Up": "BrUp",
        "Brightness Down": "BrDn",
        "Print Screen": "PrtSc",
        "Volume Up": "VolUp",
        "Volume Down": "VolDn",
        "Page Down": "PgDn",
        "Caps Lock": "Caps",
    ]

    static func short(for text: String) -> String? {
        table[text]
    }
}
