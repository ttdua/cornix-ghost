import Foundation
import Testing
@testable import CornixGhost

@Suite struct VialTransportTests {
    @Test func transportMapping() {
        let usb = VialTransport.descriptor(id: "42", properties: ["Product": "Cornix LP", "Transport": "USB"])
        #expect(usb == VialDescriptor(id: "42", product: "Cornix LP", transport: .usb, uid: nil))

        let ble = VialTransport.descriptor(id: "7", properties: ["Product": "Cornix LP", "Transport": "BluetoothLowEnergy"])
        #expect(ble.transport == .bluetooth)
        #expect(VialTransport.descriptor(id: "8", properties: ["Transport": "Bluetooth"]).transport == .bluetooth)

        let bare = VialTransport.descriptor(id: "9", properties: [:])
        #expect(bare == VialDescriptor(id: "9", product: "", transport: .bluetooth, uid: nil))
    }
}
