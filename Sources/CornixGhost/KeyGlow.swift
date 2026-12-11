import Foundation

/// One ripple pulse on a key: it starts at `start` (seconds on the glow clock) and peaks at `strength`.
struct Pulse: Equatable {
    var start: TimeInterval
    var strength: Double
}

/// Pure timing and intensity maths for key glow. Every function takes explicit times, so tests need no clock.
enum KeyGlow {
    /// Held time at which the glow reaches full intensity.
    static let riseDuration: TimeInterval = 0.6
    /// Time from release to a fully faded glow.
    static let fadeDuration: TimeInterval = 0.9
    /// Lifetime of one ripple pulse, from its start.
    static let pulseDuration: TimeInterval = 1.2
    /// Key units from the pressed key's centre within which keys receive a pulse (inclusive).
    static let reach = 4.0
    /// Most pulses kept per key, oldest first; the newest are kept when the cap is exceeded.
    static let maxPulses = 4

    /// Glow intensity for a key held `held` seconds: 0.55 at press, 1.0 from `riseDuration`, ease-out in between.
    /// Ease-out is `1 - (1 - t)^2`.
    static func level(held: TimeInterval) -> Double {
        let t = min(max(held / riseDuration, 0), 1)
        let easeOut = 1 - (1 - t) * (1 - t)
        return 0.55 + 0.45 * easeOut
    }

    /// Remaining intensity `age` seconds after release, starting from `level`; 0 from `fadeDuration`.
    static func fade(from level: Double, age: TimeInterval) -> Double {
        guard age < fadeDuration else { return 0 }
        let remaining = 1 - max(age, 0) / fadeDuration
        return level * pow(remaining, 1.6)
    }

    /// Opacity of a key's own cap and legend: 1 from the press level at which a held key starts (0.55),
    /// fading with the release fade, or `pulseFraction` while a ripple passes; the larger of the two.
    static func capOpacity(press: Double, pulseFraction: Double) -> Double {
        max(min(1, max(press, 0) / 0.55), min(max(pulseFraction, 0), 1))
    }

    /// `pulse` at `now` as a fraction of its strength: 1 at its start, linear to 0 over `pulseDuration`.
    static func pulseFraction(_ p: Pulse, now: TimeInterval) -> Double {
        p.strength > 0 ? pulse(p, now: now) / p.strength : 0
    }

    /// Whether a key `distance` units from the press is within `reach`. Tolerates floating error from rotated
    /// key centres, so a key exactly `reach` away is included.
    static func isInReach(distance: Double) -> Bool {
        distance <= reach + 1e-9
    }

    /// Ripple start delay for a key `distance` key units from the press: one second per 7 units.
    static func pulseDelay(distance: Double) -> TimeInterval {
        distance / 7
    }

    /// Peak ripple strength for a key `distance` key units from the press.
    static func pulseStrength(distance: Double) -> Double {
        0.55 * (1 - distance / reach * 0.5)
    }

    /// Intensity of `pulse` at `now`: 0 before its start, then linear decay to 0 over `pulseDuration`.
    static func pulse(_ pulse: Pulse, now: TimeInterval) -> Double {
        let age = now - pulse.start
        guard age >= 0, age < pulseDuration else { return 0 }
        return pulse.strength * (1 - age / pulseDuration)
    }
}

extension KeyGlow {
    /// Glow-clock time after which a key needs no more frames, or nil when it has none to draw. A held key
    /// is animated only while it rises (`pressedAt + riseDuration`) and then holds a static full glow;
    /// its release or a new pulse changes the state, which rebuilds the schedule.
    static func endTime(pressed: Bool, pressedAt: TimeInterval?, releasedAt: TimeInterval?,
                        pulses: [Pulse]) -> TimeInterval? {
        var ends = pulses.map { $0.start + pulseDuration }
        if pressed {
            if let pressedAt { ends.append(pressedAt + riseDuration) }
        } else if let releasedAt {
            ends.append(releasedAt + fadeDuration)
        }
        return ends.max() ?? (pressed ? 0 : nil)
    }
}
