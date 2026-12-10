import Combine
import Foundation
import Testing
@testable import CornixGhost

@MainActor
@Suite struct GhostModelTests {
    private func makeSettings() -> Settings {
        let name = "GhostModelTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return Settings(defaults: defaults)
    }

    private func layout(layers: Int) -> VialLayout {
        VialLayout(uid: "u", name: "", firmware: "", rows: 1, cols: 1,
                   keymap: Array(repeating: [[UInt16(0x14)]], count: layers),
                   customKeycodes: [], kle: Data(#"[["0,0"]]"#.utf8))
    }

    @Test func stepsThroughTenLayersAndWraps() {
        let model = GhostModel(settings: makeSettings())
        model.layout = layout(layers: 10)
        var seen: [Int] = []
        for _ in 0..<10 { model.step(by: 1); seen.append(model.layerIndex) }
        #expect(seen == [1, 2, 3, 4, 5, 6, 7, 8, 9, 0])
        model.step(by: -1)
        #expect(model.layerIndex == 9)
    }

    @Test func resetGoesToZero() {
        let model = GhostModel(settings: makeSettings())
        model.layout = layout(layers: 4)
        model.step(by: 2)
        model.resetLayer()
        #expect(model.layerIndex == 0)
    }

    @Test func noLayoutIsNoOp() {
        let model = GhostModel(settings: makeSettings())
        model.step(by: 1)
        #expect(model.layerIndex == 0)
        #expect(model.layerName == "Layer 0")
    }

    @Test func customNameOnlyForNamedLayer() {
        let settings = makeSettings()
        settings.layerNames = ["2": "Nav"]
        let model = GhostModel(settings: settings)
        model.layout = layout(layers: 4)
        model.step(by: 2)
        #expect(model.layerName == "Nav")
        model.step(by: 1)
        #expect(model.layerName == "Layer 3")
    }

    @Test func nameChangeNotifiesObservers() {
        let settings = makeSettings()
        let model = GhostModel(settings: settings)
        var fired = 0
        let token = model.objectWillChange.sink { fired += 1 }
        settings.layerNames = ["0": "Base"]
        #expect(fired > 0)
        #expect(model.layerName == "Base")
        token.cancel()
    }

    @Test func layoutChangeClampsLayerAndCachesKeys() {
        let model = GhostModel(settings: makeSettings())
        model.layout = layout(layers: 4)
        #expect(model.keys.count == 1)
        model.step(by: -1)
        #expect(model.layerIndex == 3)
        model.layout = layout(layers: 2)
        #expect(model.layerIndex == 1)
        model.layout = nil
        #expect(model.layerIndex == 0 && model.keys.isEmpty)
    }

    // MARK: Connection-driven visibility and status

    private func visible(_ shown: Bool = true, hide: Bool, _ connection: ConnectionState) -> Bool {
        GhostVisibility.effective(ghostVisible: shown, hideWhenUnplugged: hide, connection: connection)
    }

    @Test func connectionDefaultsToNotConnected() {
        #expect(GhostModel(settings: makeSettings()).connection == .notConnected)
    }

    @Test func effectiveVisibilityHiddenWhenUnplugged() {
        #expect(!visible(hide: true, .notConnected))
        #expect(visible(hide: true, .usb))
        #expect(visible(hide: true, .bluetooth))
    }

    @Test func effectiveVisibilityPausedStaysVisible() {
        #expect(visible(hide: true, .pausedForEntropy))
    }

    @Test func effectiveVisibilityManualPauseStaysVisible() {
        #expect(visible(hide: true, .pausedManually))
    }

    @Test func statusTextManualPause() {
        #expect(GhostVisibility.statusText(.pausedManually) == "Paused")
    }

    @Test func pausedBadgeText() {
        #expect(GhostVisibility.pausedBadgeText(.pausedForEntropy) == "Paused — Entropy is open")
        #expect(GhostVisibility.pausedBadgeText(.pausedManually) == "Paused")
        #expect(GhostVisibility.pausedBadgeText(.usb) == nil)
        #expect(GhostVisibility.pausedBadgeText(.bluetooth) == nil)
        #expect(GhostVisibility.pausedBadgeText(.notConnected) == nil)
    }

    @Test func effectiveVisibilityToggleOff() {
        #expect(visible(hide: false, .notConnected))
    }

    @Test func effectiveVisibilityManualHide() {
        for state: ConnectionState in [.notConnected, .usb, .bluetooth, .pausedForEntropy, .pausedManually] {
            #expect(!visible(false, hide: true, state))
            #expect(!visible(false, hide: false, state))
        }
    }

    @Test func reloadDisabledWhenNotConnected() {
        #expect(!GhostVisibility.reloadEnabled(.notConnected))
        #expect(GhostVisibility.reloadEnabled(.usb))
        #expect(GhostVisibility.reloadEnabled(.bluetooth))
    }

    @Test func reloadDisabledWhenPaused() {
        #expect(!GhostVisibility.reloadEnabled(.pausedForEntropy))
    }

    @Test func reloadDisabledWhenManuallyPaused() {
        #expect(!GhostVisibility.reloadEnabled(.pausedManually))
    }

    @Test func placeholderTextNoKeyboard() {
        let model = GhostModel(settings: makeSettings())
        #expect(GhostVisibility.showsPlaceholder(layout: model.layout, connection: model.connection))
        #expect(GhostVisibility.showsPlaceholder(layout: nil, connection: .pausedForEntropy))
        #expect(model.layerName == "Layer 0")
    }

    @Test func placeholderTextHiddenWhenConnected() {
        #expect(!GhostVisibility.showsPlaceholder(layout: nil, connection: .usb))
        #expect(!GhostVisibility.showsPlaceholder(layout: nil, connection: .bluetooth))
        #expect(!GhostVisibility.showsPlaceholder(layout: layout(layers: 1), connection: .notConnected))
    }
}
