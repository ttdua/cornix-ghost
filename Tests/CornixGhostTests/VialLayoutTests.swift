import Foundation
import Testing
@testable import CornixGhost

@Suite struct VialLayoutTests {
    private func fixtureLayout() throws -> VialLayout {
        try VialLayout.decode(definition: Fixtures.definition(), keymap: Fixtures.keymap(), uid: Fixtures.uid)
    }

    @Test func fixtureDecodes() throws {
        let layout = try fixtureLayout()
        #expect(layout.uid == Fixtures.uid)
        #expect(layout.name == "HID Keyboard")
        #expect(layout.firmware == "V1.12")
        #expect(layout.rows == 8)
        #expect(layout.cols == 7)
        #expect(layout.layerCount == 10)
        #expect(layout.keymap[0].count == 8)
        #expect(layout.keymap[0][0].count == 7)
        #expect(layout.customKeycodes.count == 8)
        #expect(layout.customKeycodes[0] == CustomKeycode(name: "BT0", title: "Bluetooth Channel 0", shortName: "BT0"))
    }

    @Test func keymapIsBigEndianLayerMajor() throws {
        // Layer 0, row 0 starts with 0x0029 then 0x0014 (Q), per the fixture buffer.
        let layout = try fixtureLayout()
        #expect(layout.keymap[0][0][0] == 0x0029)
        #expect(layout.keymap[0][0][1] == 0x0014)
    }

    @Test func badBuffer() throws {
        let definition = try Fixtures.definition()
        let keymap = try Fixtures.keymap()
        #expect(throws: VialLayoutError.badBuffer) {
            _ = try VialLayout.decode(definition: definition, keymap: Data(), uid: Fixtures.uid)
        }
        #expect(throws: VialLayoutError.badBuffer) {
            _ = try VialLayout.decode(definition: definition, keymap: keymap.prefix(1119), uid: Fixtures.uid)
        }
    }

    @Test func badDefinition() throws {
        let keymap = try Fixtures.keymap()
        let noLayouts = Data(#"{"matrix":{"rows":8,"cols":7}}"#.utf8)
        let noKeys = Data(#"{"matrix":{"rows":8,"cols":7},"layouts":{"keymap":[]}}"#.utf8)
        #expect(throws: VialLayoutError.badDefinition) {
            _ = try VialLayout.decode(definition: noLayouts, keymap: keymap, uid: Fixtures.uid)
        }
        #expect(throws: VialLayoutError.badDefinition) {
            _ = try VialLayout.decode(definition: noKeys, keymap: keymap, uid: Fixtures.uid)
        }
    }
}
