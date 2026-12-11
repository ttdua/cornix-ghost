import Testing
@testable import CornixGhost

@Suite struct DisplayPolicyTests {
    private func input(
        _ mode: DisplayMode,
        onBase: Bool = true,
        anyKeyHeld: Bool = false,
        peeking: Bool = false,
        editing: Bool = false,
        showBaseGhost: Bool = false,
        dimOnBase: Bool = true
    ) -> DisplayPolicy.Input {
        DisplayPolicy.Input(
            mode: mode, onBase: onBase, anyKeyHeld: anyKeyHeld, peeking: peeking,
            editing: editing, showBaseGhost: showBaseGhost, dimOnBase: dimOnBase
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
        // (onBase, anyKeyHeld, dimOnBase) -> level
        let rows: [(Bool, Bool, Bool, Double)] = [
            (false, false, true, 1),
            (false, true, true, 1),
            (false, false, false, 1),
            (false, true, false, 1),
            (true, true, true, 1),
            (true, true, false, 1),
            (true, false, true, 0.25),
            (true, false, false, 1),
        ]
        for (onBase, held, dim, level) in rows {
            #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: onBase, anyKeyHeld: held, dimOnBase: dim)) == level)
        }
    }

    @Test func onlyOffBaseTable() {
        for held in [false, true] {
            #expect(DisplayPolicy.capLevel(input(.onlyOffBase, onBase: true, anyKeyHeld: held)) == 0)
            #expect(DisplayPolicy.capLevel(input(.onlyOffBase, onBase: false, anyKeyHeld: held)) == 1)
        }
    }

    @Test func lightShowTable() {
        // (onBase, anyKeyHeld, showBaseGhost) -> level
        let rows: [(Bool, Bool, Bool, Double)] = [
            (true, false, false, 0),
            (true, true, false, 0),
            (false, false, false, 0),
            (false, true, false, 0),
            (true, false, true, 0.12),
            (true, true, true, 0.12),
            (false, false, true, 0.12),
            (false, true, true, 0.12),
        ]
        for (onBase, held, ghost, level) in rows {
            #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: onBase, anyKeyHeld: held, showBaseGhost: ghost)) == level)
        }
    }

    @Test func lightShowLayersTable() {
        // (onBase, anyKeyHeld, showBaseGhost) -> level
        let rows: [(Bool, Bool, Bool, Double)] = [
            (true, false, false, 0),
            (true, true, false, 0),
            (false, false, false, 0.3),
            (false, true, false, 0.3),
            (true, false, true, 0.12),
            (true, true, true, 0.12),
            (false, false, true, 0.3),
            (false, true, true, 0.3),
        ]
        for (onBase, held, ghost, level) in rows {
            #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: onBase, anyKeyHeld: held, showBaseGhost: ghost)) == level)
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
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: false, editing: true) == false)
        #expect(DisplayPolicy.capLevel(input(.hud, editing: true)) == 0)
    }

    @Test func hudPeekShowsBoard() {
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: true, editing: false) == true)
        #expect(DisplayPolicy.capLevel(input(.hud, peeking: true)) == 1)
    }

    @Test func hudIdleShowsNoBoard() {
        #expect(DisplayPolicy.showsBoard(mode: .hud, peeking: false, editing: false) == false)
        #expect(DisplayPolicy.capLevel(input(.hud, onBase: false, anyKeyHeld: true)) == 0)
    }

    @Test func fadeDurationIs0_25() {
        #expect(DisplayPolicy.fadeDuration == 0.25)
    }

    @Test func lightShowIdleLevelZero() {
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: true)) == 0)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: false)) == 0)
    }

    @Test func levelDropsToZeroOnBase() {
        // Light Show + Off-Base Layers on the base layer: a held key leaves no cap beneath it, and release keeps it at 0.
        #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: true, anyKeyHeld: true)) == 0)
        #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: true, anyKeyHeld: false)) == 0)
    }

    @Test func offBaseLevelFollowsShownLayer() {
        #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: false)) == 0.3)
        #expect(DisplayPolicy.capLevel(input(.lightShowLayers, onBase: true)) == 0)
    }

    @Test func modeChangeChangesLevel() {
        #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: false)) == 1)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: false)) == 0)
    }

    @Test func settingsIgnoredOutsideTheirModes() {
        // showBaseGhost applies only to Light Show; dimOnBase only to Full Layout.
        #expect(DisplayPolicy.capLevel(input(.fullLayout, onBase: true, showBaseGhost: true, dimOnBase: false)) == 1)
        #expect(DisplayPolicy.capLevel(input(.lightShow, onBase: true, dimOnBase: true)) == 0)
    }
}
