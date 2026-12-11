import Foundation
import Testing
@testable import CornixGhost

@Suite struct KeyGlowTests {
    private func near(_ a: Double, _ b: Double, tolerance: Double = 1e-6) -> Bool {
        abs(a - b) < tolerance
    }

    @Test func levelRisesWithHold() {
        #expect(near(KeyGlow.level(held: 0), 0.55))
        #expect(near(KeyGlow.level(held: 0.3), 0.8875))
        #expect(near(KeyGlow.level(held: 0.6), 1.0))
        #expect(near(KeyGlow.level(held: 2), 1.0))
        let samples = stride(from: 0.0, through: 0.6, by: 0.05).map { KeyGlow.level(held: $0) }
        #expect(zip(samples, samples.dropFirst()).allSatisfy { $0 <= $1 })
    }

    @Test func fadeFallsToZero() {
        #expect(near(KeyGlow.fade(from: 1.0, age: 0), 1.0))
        #expect(near(KeyGlow.fade(from: 1.0, age: 0.45), 0.32988, tolerance: 1e-4))
        #expect(KeyGlow.fade(from: 1.0, age: 0.9) == 0)
        #expect(near(KeyGlow.fade(from: 0.8, age: 0), 0.8))
        #expect(near(KeyGlow.fade(from: 0.8, age: 0.45), 0.8 * 0.32988, tolerance: 1e-4))
        #expect(KeyGlow.fade(from: 0.8, age: 0.9) == 0)
        let samples = stride(from: 0.0, through: 0.9, by: 0.05).map { KeyGlow.fade(from: 1.0, age: $0) }
        #expect(zip(samples, samples.dropFirst()).allSatisfy { $0 >= $1 })
    }

    /// Reach is inclusive, with 1e-9 tolerance for a rotated key centre that is 4 units away up to floating error.
    @Test func reachIsInclusiveWithTolerance() {
        #expect(KeyGlow.isInReach(distance: 4))
        #expect(KeyGlow.isInReach(distance: 4 + 1e-12))
        #expect(KeyGlow.isInReach(distance: 4 + 5e-10))
        #expect(!KeyGlow.isInReach(distance: 4 + 1e-6))
        #expect(!KeyGlow.isInReach(distance: 5))
    }

    @Test func pulseDelayGrowsWithDistance() {
        #expect(near(KeyGlow.pulseDelay(distance: 2.1), 0.3))
        #expect(near(KeyGlow.pulseDelay(distance: 0), 0))
    }

    @Test func pulseStrengthFallsWithDistance() {
        let near1 = KeyGlow.pulseStrength(distance: 1)
        let far4 = KeyGlow.pulseStrength(distance: 4)
        #expect(near1 > far4)
        #expect(near1 <= 0.55 && far4 <= 0.55)
        #expect(near(far4, 0.275))
    }

    @Test func pulseDecaysLinearlyFromStart() {
        let p = Pulse(start: 1, strength: 0.5)
        #expect(KeyGlow.pulse(p, now: 0.9) == 0)
        #expect(near(KeyGlow.pulse(p, now: 1.0), 0.5))
        #expect(near(KeyGlow.pulse(p, now: 1.6), 0.25))
        #expect(KeyGlow.pulse(p, now: 2.2) == 0)
    }

    @Test func restIsInactive() {
        #expect(KeyGlow.isActive(pressed: false, releasedAt: nil, pulses: [], now: 5) == false)
    }

    @Test func heldIsActive() {
        #expect(KeyGlow.isActive(pressed: true, releasedAt: nil, pulses: [], now: 5))
    }

    @Test func inactiveAfterFade() {
        #expect(KeyGlow.isActive(pressed: false, releasedAt: 0, pulses: [], now: 0.89))
        #expect(KeyGlow.isActive(pressed: false, releasedAt: 0, pulses: [], now: 0.9) == false)
    }

    @Test func activeWhilePulseWaitsForStart() {
        let pulses = [Pulse(start: 2, strength: 0.3)]
        #expect(KeyGlow.isActive(pressed: false, releasedAt: nil, pulses: pulses, now: 0))
        #expect(KeyGlow.isActive(pressed: false, releasedAt: nil, pulses: pulses, now: 3.1))
        #expect(KeyGlow.isActive(pressed: false, releasedAt: nil, pulses: pulses, now: 3.3) == false)
    }

    @Test func limitsMatchSpec() {
        #expect(KeyGlow.reach == 4.0)
        #expect(KeyGlow.maxPulses == 4)
    }
}

@Suite struct KeyGlowEndTimeTests {
    private let pulse = Pulse(start: 2, strength: 0.5)

    @Test func restHasNoEnd() {
        #expect(KeyGlow.endTime(pressed: false, pressedAt: nil, releasedAt: nil, pulses: []) == nil)
    }

    @Test func heldEndsAfterRise() {
        #expect(KeyGlow.endTime(pressed: true, pressedAt: 2, releasedAt: nil, pulses: []) == 2.6)
    }

    @Test func heldWithLaterPulseEndsAtPulse() {
        let later = Pulse(start: 5, strength: 0.3)
        #expect(KeyGlow.endTime(pressed: true, pressedAt: 2, releasedAt: nil, pulses: [later]) == 6.2)
    }

    @Test func releaseEndsAfterFade() {
        #expect(KeyGlow.endTime(pressed: false, pressedAt: 0, releasedAt: 1, pulses: []) == 1.9)
    }

    @Test func pulsesEndAtLatest() {
        let later = Pulse(start: 3, strength: 0.3)
        #expect(KeyGlow.endTime(pressed: false, pressedAt: nil, releasedAt: nil, pulses: [pulse, later]) == 4.2)
        #expect(KeyGlow.endTime(pressed: false, pressedAt: 4, releasedAt: 5, pulses: [pulse]) == 5.9)
    }

    @Test func scheduleEndsByItself() {
        let start = Date(timeIntervalSince1970: 0)
        let dates = Array(KeyGlowSchedule(end: start.addingTimeInterval(0.105)).entries(from: start, mode: .normal))
        #expect(dates.count == 7)
        #expect(dates.first == start)
        var past = KeyGlowSchedule(end: start.addingTimeInterval(-1)).entries(from: start, mode: .normal)
        #expect(past.next() == nil)
    }
}
