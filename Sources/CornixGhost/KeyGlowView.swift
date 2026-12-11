import SwiftUI

/// The press glow of one key, placed over the cap: bloom, soft shadow and ripple pulses, drawn from
/// `KeyGlow` values. The only view that observes a `KeyPressState`, so a press re-evaluates this view
/// alone. At rest it draws nothing and has no schedule; while active, frames run on `KeyGlowSchedule`,
/// which ends by itself when the glow has finished.
struct KeyGlowView: View {
    @ObservedObject var state: KeyPressState
    let model: GhostModel
    let key: KLEKey
    let resolved: ResolvedKey
    /// The layer a held layer key switches to, if any.
    let tintLayer: Int?
    let style: GlowStyle
    let unit: CGFloat
    /// Top-left of the board in key units.
    let origin: CGPoint

    private var radius: CGFloat { unit * 0.12 }

    /// Press part: a held layer key glows in its target's colour.
    private var color: Color {
        style.color(for: key, tintLayer: tintLayer, origin: origin)
    }

    /// Pulse part: the normal colour, whatever the key's own layer tint.
    private var pulseColor: Color {
        style.pulseColor(for: key, origin: origin)
    }

    var body: some View {
        // Evaluated on every state change, so the schedule is rebuilt from the new state.
        if let end = KeyGlow.endTime(pressed: state.pressed, pressedAt: state.pressedAt,
                                     releasedAt: state.releasedAt, pulses: state.pulses) {
            let remaining = end - model.glowNow
            if remaining > 0 {
                TimelineView(KeyGlowSchedule(end: Date().addingTimeInterval(remaining))) { _ in
                    content(now: model.glowNow)
                }
            } else if state.pressed {
                // Held past the rise: a static full glow, no frames.
                content(now: model.glowNow)
            }
        }
    }

    /// The pressed key's own cap and legend (independent of the cap layer's level, so a key typed while the
    /// board is hidden stays readable), then the glow above it. A ripple pulse draws the legend too.
    private func content(now: TimeInterval) -> some View {
        ZStack(alignment: .topLeading) {
            let pulseFraction = state.pulses.map { KeyGlow.pulseFraction($0, now: now) }.max() ?? 0
            let capOpacity = KeyGlow.capOpacity(press: pressLevel(now: now), pulseFraction: pulseFraction)
            if capOpacity > 0 {
                KeyView(key: key, resolved: resolved, unit: unit, origin: origin)
                    .opacity(capOpacity)
                    .allowsHitTesting(false)
            }
            glow(now: now).modifier(KeyPlacement(key: key, unit: unit, origin: origin))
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
                shape.fill(pulseColor.opacity(pulse * 0.8))
                shape.strokeBorder(pulseColor.opacity(min(pulse * 1.6, 1)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
    }
}
