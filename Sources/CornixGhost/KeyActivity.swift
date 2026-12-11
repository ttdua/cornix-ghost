import Combine

/// Whether any key is held. Publishes only when the pressed set goes from empty to non-empty or back, so a
/// press while another key is held notifies nothing.
final class KeyActivity: ObservableObject {
    @Published private(set) var anyHeld = false

    /// Takes the current number of held keys; publishes only on the empty↔non-empty edges.
    func update(pressedCount: Int) {
        let held = pressedCount > 0
        guard held != anyHeld else { return }
        anyHeld = held
    }

    /// Clears the signal, e.g. when the live state is dropped.
    func reset() {
        guard anyHeld else { return }
        anyHeld = false
    }
}
