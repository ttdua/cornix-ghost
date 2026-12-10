import Combine

/// Whether the key at one matrix position is held. One object per position, so a press notifies only the
/// views of that position; `GhostModel` sets it only when the value changes.
final class KeyPressState: ObservableObject {
    @Published var pressed = false
}
