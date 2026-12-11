/// Choices and state changes behind the Appearance menu's Ripples and Colour Mode items.
enum KeyEffectMenu {
    static let colourModes: [(mode: KeyColorMode, title: String)] = [
        (.layerColors, "Layer Colours"),
        (.rainbow, "Rainbow"),
    ]

    static func toggleRipples(settings: Settings) {
        settings.ripples.toggle()
    }

    static func selectColourMode(_ mode: KeyColorMode, settings: Settings) {
        settings.keyColorMode = mode
    }
}
