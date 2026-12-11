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
