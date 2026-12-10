import Testing
@testable import CornixGhost

@Suite struct DeviceChoiceTests {
    private func descriptor(_ id: String, _ product: String, uid: String? = nil) -> VialDescriptor {
        VialDescriptor(id: id, product: product, transport: .usb, uid: uid)
    }

    @Test func lastUsedWins() {
        let list = [descriptor("1", "Cornix LP"), descriptor("2", "Other Board", uid: "abc")]
        #expect(DeviceChoice.pick(list, lastUsed: "abc")?.id == "2")
    }

    @Test func cornixPreferred() {
        let list = [descriptor("1", "Other Board"), descriptor("2", "cornix LP")]
        #expect(DeviceChoice.pick(list, lastUsed: nil)?.id == "2")
    }

    @Test func otherBoardOnly() {
        #expect(DeviceChoice.pick([descriptor("1", "Other Board")], lastUsed: "abc")?.id == "1")
    }

    @Test func noneWhenEmpty() {
        #expect(DeviceChoice.pick([], lastUsed: "abc") == nil)
    }
}
