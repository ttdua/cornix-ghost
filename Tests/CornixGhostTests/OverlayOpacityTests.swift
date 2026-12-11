import Testing
@testable import CornixGhost

@Suite struct OverlayOpacityTests {
    private func value(setting: Double = 0.5, hovered: Bool = false, editing: Bool = false, peeking: Bool = false) -> Double {
        OverlayOpacity.value(setting: setting, hovered: hovered, editing: editing, peeking: peeking)
    }

    @Test func hoveredIsOneTenth() {
        #expect(OverlayOpacity.hovered == 0.1)
        #expect(value(hovered: true) == 0.1)
    }

    @Test func fadeDurationIs0_15() {
        #expect(OverlayOpacity.fadeDuration == 0.15)
    }

    @Test func leaveRestoresSetting() {
        #expect(value(hovered: false) == 0.5)
    }

    /// Setting 0.5: edit mode 0.9, hover 0.1, peek 0.9, otherwise the setting.
    @Test func precedenceTable() {
        for hovered in [false, true] {
            #expect(value(hovered: hovered, editing: true) == 0.9)
        }
        #expect(value(hovered: true) == 0.1)
        #expect(value(peeking: true) == 0.9)
        #expect(value() == 0.5)
    }

    @Test func editingNeverFaded() {
        #expect(value(setting: 0.2, hovered: true, editing: true) == 0.9)
        #expect(value(setting: 0.95, hovered: true, editing: true) == 0.95)
    }

    @Test func hoveredWhilePeeking() {
        #expect(value(hovered: true, peeking: true) == 0.1)
    }
}
