import Testing
@testable import CornixGhost

@Suite struct LayerStackTests {
    @Test func defaultsToZero() {
        #expect(LayerStack().activeLayer == 0)
    }

    @Test func highestWins() {
        var stack = LayerStack()
        stack.momentary[MatrixPosition(row: 0, col: 0)] = 1
        stack.toggled = [2]
        stack.oneShot = 1
        #expect(stack.activeLayer == 2)
    }

    @Test func defaultAboveMomentary() {
        var stack = LayerStack()
        stack.defaultLayer = 2
        stack.momentary[MatrixPosition(row: 0, col: 0)] = 1
        #expect(stack.activeLayer == 2)
    }

    @Test func ignoresOutOfRangeLayer() {
        var stack = LayerStack()
        stack.layerCount = 4
        stack.momentary[MatrixPosition(row: 0, col: 0)] = 9
        stack.toggled = [4]
        #expect(stack.activeLayer == 0)
        stack.toggled = [3]
        #expect(stack.activeLayer == 3)
    }
}
