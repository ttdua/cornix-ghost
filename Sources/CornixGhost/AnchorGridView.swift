import AppKit

/// The Position menu's picker: a small screen with nine cells, one for each anchor. The chosen
/// one is lit; a click picks a cell and closes the menu.
final class AnchorGridView: NSView {
    private let current: ScreenAnchor?
    private let onPick: (ScreenAnchor) -> Void
    private var hovered: ScreenAnchor?

    private static let screenSize = NSSize(width: 132, height: 84)
    private static let inset: CGFloat = 14

    init(current: ScreenAnchor?, onPick: @escaping (ScreenAnchor) -> Void) {
        self.current = current
        self.onPick = onPick
        super.init(frame: NSRect(x: 0, y: 0, width: Self.screenSize.width + Self.inset * 2, height: Self.screenSize.height + 12))
        setAccessibilityLabel("Position on the screen")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override var isFlipped: Bool { true } // rows from the top, like the anchors

    private var screenRect: NSRect {
        NSRect(x: (bounds.width - Self.screenSize.width) / 2, y: (bounds.height - Self.screenSize.height) / 2,
               width: Self.screenSize.width, height: Self.screenSize.height)
    }

    /// The third of the little screen an anchor stands for.
    private func zone(_ anchor: ScreenAnchor) -> NSRect {
        let screen = screenRect
        let w = screen.width / 3, h = screen.height / 3
        return NSRect(x: screen.minX + CGFloat(anchor.horizontal + 1) * w, y: screen.minY + CGFloat(anchor.vertical + 1) * h,
                      width: w, height: h)
    }

    /// The mark drawn in an anchor's zone, pushed towards the edges it hangs from.
    private func cell(_ anchor: ScreenAnchor) -> NSRect {
        let zone = zone(anchor)
        let size = NSSize(width: 26, height: 14), gap: CGFloat = 7
        let x = anchor.horizontal < 0 ? zone.minX + gap : anchor.horizontal > 0 ? zone.maxX - gap - size.width : zone.midX - size.width / 2
        let y = anchor.vertical < 0 ? zone.minY + gap : anchor.vertical > 0 ? zone.maxY - gap - size.height : zone.midY - size.height / 2
        return NSRect(origin: NSPoint(x: x, y: y), size: size)
    }

    private func anchor(at point: NSPoint) -> ScreenAnchor? {
        ScreenAnchor.allCases.first { zone($0).contains(point) }
    }

    override func draw(_ dirtyRect: NSRect) {
        let frame = NSBezierPath(roundedRect: screenRect, xRadius: 8, yRadius: 8)
        NSColor.labelColor.withAlphaComponent(0.06).setFill()
        frame.fill()
        NSColor.labelColor.withAlphaComponent(0.25).setStroke()
        frame.lineWidth = 1
        frame.stroke()
        for anchor in ScreenAnchor.allCases {
            let color: NSColor
            if anchor == current {
                color = .controlAccentColor
            } else if anchor == hovered {
                color = NSColor.labelColor.withAlphaComponent(0.55)
            } else {
                color = NSColor.labelColor.withAlphaComponent(0.2)
            }
            color.setFill()
            NSBezierPath(roundedRect: cell(anchor), xRadius: 3.5, yRadius: 3.5).fill()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: nil))
    }

    private func hover(_ anchor: ScreenAnchor?) {
        guard anchor != hovered else { return }
        hovered = anchor
        toolTip = anchor?.title
        needsDisplay = true
    }

    override func mouseMoved(with event: NSEvent) {
        hover(anchor(at: convert(event.locationInWindow, from: nil)))
    }

    override func mouseExited(with event: NSEvent) {
        hover(nil)
    }

    override func mouseUp(with event: NSEvent) {
        guard let anchor = anchor(at: convert(event.locationInWindow, from: nil)) else { return }
        enclosingMenuItem?.menu?.cancelTracking()
        onPick(anchor)
    }
}
