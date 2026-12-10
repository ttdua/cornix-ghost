import Combine

/// Overlay state the ghost and its menu bind to. Visibility lives in `Settings.ghostVisible`.
final class GhostModel: ObservableObject {
    /// Shown on the badge. Placeholder until layers come back with the keyboard data.
    @Published var layerName = "Layer 0"
    @Published var isEditing = false
    /// Hotkey held: show the ghost at full strength, whatever the mode.
    @Published var isPeeking = false
}
