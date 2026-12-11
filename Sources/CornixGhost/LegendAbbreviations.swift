/// Short forms of legends too long for a key cap at the smallest scale; see `LegendFit`.
enum LegendAbbreviations {
    /// Full text to short text, for names longer than 7 characters. Fixture chords (`⇧⌘4`, `⇧⌥←`, `⌃⌘␣`, ...)
    /// overflow at scale 0.6 but have no unambiguous short form, so they truncate.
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
