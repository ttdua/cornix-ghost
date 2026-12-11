import Testing
@testable import CornixGhost

@Suite struct DisplayPolicyTests {
    private func input(
        _ mode: DisplayMode,
        onBase: Bool = true,
        peeking: Bool = false,
        editing: Bool = false,
        showBaseGhost: Bool = false
    ) -> DisplayPolicy.Input {
        DisplayPolicy.Input(
            mode: mode, onBase: onBase, peeking: peeking,
            editing: editing, showBaseGhost: showBaseGhost
        )
    }

    @Test func titlesMatchMenu() {
        #expect(DisplayMode.fullLayout.title == "Full Layout")
        #expect(DisplayMode.onlyOffBase.title == "Only Off the Base Layer")
        #expect(DisplayMode.lightShow.title == "Light Show")
        #expect(DisplayMode.lightShowLayers.title == "Light Show + Off-Base Layers")
        #expect(DisplayMode.hud.title == "HUD (Layer Name Only)")
    }

    @Test func nextDisplayModeFollowsMenuOrderAndWrapsFromHud() {
        #expect(DisplayMode.fullLayout.next == .onlyOffBase)
        #expect(DisplayMode.onlyOffBase.next == .lightShow)
        #expect(DisplayMode.lightShow.next == .lightShowLayers)
        #expect(DisplayMode.lightShowLayers.next == .hud)
        #expect(DisplayMode.hud.next == .fullLayout)
    }

    @Test func fullLayoutTable() {
        for onBase in [true, false] {
            #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: onBase)) == 1)
        }
    }

    @Test func onlyOffBaseTable() {
        #expect(DisplayPolicy.capLevel(input(.onlyOffBase, onBase: true)) == 0)
        #expect(DisplayPolicy.capLevel(input(.onlyOffBase, onBase: false)) == 1)
    }

    @Test func lightShowTable() {
        for onBase in [true, false] {
            #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: onBase, showBaseGhost: false)) == 0)
            #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: onBase, showBaseGhost: true)) == 1)
        }
    }

    @Test func lightShowLayersTable() {
        // (onBase, showBaseGhost) -> level
        let rows: [(Bool, Bool, Double)] = [(true, false, 0), (true, true, 1), (false, false, 1), (false, true, 1)]
        for (onBase, ghost, level) in rows {
            #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: onBase, showBaseGhost: ghost)) == level)
        }
    }

    @Test func peekAndEditForceBoard() {
        for mode in [DisplayMode.fullLayout, .onlyOffBase, .lightShow, .lightShowLayers] {
            for onBase in [true, false] {
                #expect(DisplayPolicy.capLevel(input(mode, onBase: onBase, peeking: true)) == 1)
                #expect(DisplayPolicy.capLevel(input(mode, onBase: onBase, editing: true)) == 1)
            }
        }
        #expect(DisplayPolicy.capLevel(input(.hud, peeking: true)) == 1)
    }

    @Test func hudEditShowsNoBoard() {
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: false) == false)
        #expect(DisplayPolicy.capLevel(input(.hud, editing: true)) == 0)
    }

    @Test func hudPeekShowsBoard() {
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: true) == true)
        #expect(DisplayPolicy.capLevel(input(.hud, peeking: true)) == 1)
    }

    @Test func hudIdleShowsNoBoard() {
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: false) == false)
        #expect(DisplayPolicy.capLevel(input(.hud, onBase: false)) == 0)
    }

    @Test func fadeDurationIs0_25() {
        #expect(DisplayPolicy.fadeDuration == 0.25)
    }

    @Test func lightShowIdleLevelZero() {
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: true)) == 0)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: false)) == 0)
    }

    @Test func modeChangeChangesLevel() {
        #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: false)) == 1)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: false)) == 0)
    }

    @Test func settingsIgnoredOutsideTheirModes() {
        // showBaseGhost applies only to the Light Show modes.
        #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: true, showBaseGhost: true)) == 1)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: true)) == 0)
    }
}
