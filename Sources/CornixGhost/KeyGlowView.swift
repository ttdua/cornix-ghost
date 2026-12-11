import SwiftUI

/// The press glow of one key: bloom, soft shadow and ripple pulses, drawn from `KeyGlow` values. The only view
/// that observes a `KeyPressState`, so a press re-evaluates this view alone. At rest it draws nothing and has
/// no schedule; while active, frames run on `KeyGlowSchedule`, which ends by itself when the glow has finished.
struct KeyGlowView: View {
    @ObservedObject var state: KeyPressState
    unowned let model: GhostModel
    let color: Color
    let unit: CGFloat
    let radius: CGFloat

    /// Longest schedule for a held key; its release rebuilds the schedule anyway.
    private static let heldHorizon: TimeInterval = 3600

    var body: some View {
        // Evaluated on every state change, so the schedule is rebuilt from the new state.
        if let end = KeyGlow.endTime(pressed: state.pressed, releasedAt: state.releasedAt, pulses: state.pulses) {
            let remaining = min(end - model.glowNow, Self.heldHorizon)
            if remaining > 0 {
                TimelineView(KeyGlowSchedule(end: Date().addingTimeInterval(remaining))) { _ in
                    glow(now: model.glowNow)
                }
            }
        }
    }

    /// Intensity of the press part (held or fading) at `now`.
    private func pressLevel(now: TimeInterval) -> Double {
        if state.pressed {
            return KeyGlow.level(held: now - (state.pressedAt ?? now))
        }
        if let releasedAt = state.releasedAt {
            return KeyGlow.fade(from: state.releaseLevel, age: now - releasedAt)
        }
        return 0
    }

    @ViewBuilder
    private func glow(now: TimeInterval) -> some View {
        let press = pressLevel(now: now)
        let pulse = state.pulses.map { KeyGlow.pulse($0, now: now) }.max() ?? 0
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            if press > 0 {
                shape.fill(color)
                    .opacity(0.9 * press)
                    .blur(radius: unit * 0.22 * press)
                    .scaleEffect(1 + 0.12 * press)
                shape.fill(color.opacity(0.35 * press))
                    .shadow(color: color.opacity(0.7 * press), radius: unit * 0.3 * press, y: unit * 0.06)
                shape.strokeBorder(.white.opacity(press), lineWidth: 1.5)
            }
            if pulse > 0 {
                shape.fill(color.opacity(pulse * 0.8))
                shape.strokeBorder(color.opacity(min(pulse * 1.6, 1)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
    }
}
