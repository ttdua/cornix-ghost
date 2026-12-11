import Combine
import Foundation

/// Press, release and ripple state of the key at one matrix position. One object per position, so a press
/// notifies only the views of that position; `GhostModel` changes it only when the value changes.
/// Times are seconds on the glow clock (`GhostModel.glowNow`). Every update method notifies once.
final class KeyPressState: ObservableObject {
    /// Whether the key is held. Plain storage: the glow view reads it while drawing.
    private(set) var pressed = false
    /// When the current press began; nil at rest.
    private(set) var pressedAt: TimeInterval?
    /// When the key was released; nil while held or at rest.
    private(set) var releasedAt: TimeInterval?
    /// Glow intensity reached at release; the fade starts from it.
    private(set) var releaseLevel = 0.0
    /// Ripple pulses from presses of other keys, oldest first, at most `KeyGlow.maxPulses`.
    private(set) var pulses: [Pulse] = []

    /// Starts a press at `time`, restarting the glow from its base level.
    func press(at time: TimeInterval) {
        objectWillChange.send()
        pressed = true
        pressedAt = time
        releasedAt = nil
        releaseLevel = 0
    }

    /// Ends a press at `time`; the fade starts from the level reached while held.
    func release(at time: TimeInterval) {
        objectWillChange.send()
        releaseLevel = KeyGlow.level(held: time - (pressedAt ?? time))
        pressed = false
        releasedAt = time
    }

    /// Appends pulses, keeping the newest `KeyGlow.maxPulses`.
    func addPulses(_ new: [Pulse]) {
        guard !new.isEmpty else { return }
        objectWillChange.send()
        pulses = Array((pulses + new).suffix(KeyGlow.maxPulses))
    }

    /// Drops pulses in flight, e.g. when Ripples is turned off; the glow is kept.
    func clearPulses() {
        guard !pulses.isEmpty else { return }
        objectWillChange.send()
        pulses = []
    }

    /// Drops the glow, the fade and all pulses at once, with no fade-out. Notifies only if something was lit.
    func reset() {
        guard pressed || pressedAt != nil || releasedAt != nil || !pulses.isEmpty else { return }
        objectWillChange.send()
        pressed = false
        pressedAt = nil
        releasedAt = nil
        releaseLevel = 0
        pulses = []
    }
}
