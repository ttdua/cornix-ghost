import AppKit
import Combine
import SwiftUI

/// Borderless, transparent, always-on-top panel that never takes focus.
final class OverlayPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 210),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = true
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Transparent view laid over the ghost while editing: drag to move, drag the bottom-right
/// corner or scroll to resize, double-click to lock.
final class DragCatcherView: NSView {
    var onDoubleClick: (() -> Void)?
    var onScroll: ((NSEvent) -> Void)?
    var onResizeBegan: (() -> Void)?
    /// How far the pointer is from where the drag of the corner began: right and down are positive.
    var onResizeMoved: ((CGFloat, CGFloat) -> Void)?
    var onResizeEnded: (() -> Void)?

    /// Side of the square in the bottom-right corner that resizes; `EditChrome` draws the handle in it.
    /// Large enough to grab without aiming.
    static let handleSize: CGFloat = 48
    private var resizeStart: NSPoint?

    private var handleRect: NSRect {
        NSRect(x: bounds.maxX - Self.handleSize, y: bounds.minY, width: Self.handleSize, height: Self.handleSize)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if handleRect.contains(convert(event.locationInWindow, from: nil)) {
            // Screen coordinates: the window grows under the pointer while it is dragged.
            resizeStart = NSEvent.mouseLocation
            onResizeBegan?()
        } else if event.clickCount >= 2 {
            onDoubleClick?()
        } else {
            window?.performDrag(with: event)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = resizeStart else { return }
        let now = NSEvent.mouseLocation
        onResizeMoved?(now.x - start.x, start.y - now.y)
    }

    override func mouseUp(with event: NSEvent) {
        guard resizeStart != nil else { return }
        resizeStart = nil
        onResizeEnded?()
    }

    override func scrollWheel(with event: NSEvent) {
        onScroll?(event)
    }

    override func resetCursorRects() {
        let handle = handleRect
        // The open hand everywhere but over the corner handle.
        addCursorRect(NSRect(x: bounds.minX, y: handle.maxY, width: bounds.width, height: max(0, bounds.height - handle.height)),
                      cursor: .openHand)
        addCursorRect(NSRect(x: bounds.minX, y: bounds.minY, width: max(0, bounds.width - handle.width), height: handle.height),
                      cursor: .openHand)
        addCursorRect(handle, cursor: Self.resizeCursor)
    }

    /// The diagonal two-way arrow: the system's on macOS 15 and later, drawn here before that.
    private static let resizeCursor: NSCursor = {
        if #available(macOS 15.0, *) {
            return .frameResize(position: .bottomRight, directions: .all)
        }
        let size = NSSize(width: 22, height: 22)
        let image = NSImage(size: size, flipped: true) { _ in
            // An arrow from the top left to the bottom right with a head at both ends.
            let arrow = NSBezierPath()
            let a = NSPoint(x: 4, y: 4), b = NSPoint(x: 18, y: 18), head: CGFloat = 6
            arrow.move(to: a)
            arrow.line(to: b)
            arrow.move(to: NSPoint(x: a.x + head, y: a.y))
            arrow.line(to: a)
            arrow.line(to: NSPoint(x: a.x, y: a.y + head))
            arrow.move(to: NSPoint(x: b.x - head, y: b.y))
            arrow.line(to: b)
            arrow.line(to: NSPoint(x: b.x, y: b.y - head))
            arrow.lineCapStyle = .round
            arrow.lineJoinStyle = .round
            NSColor.white.setStroke()
            arrow.lineWidth = 4.5
            arrow.stroke()
            NSColor.black.setStroke()
            arrow.lineWidth = 2
            arrow.stroke()
            return true
        }
        return NSCursor(image: image, hotSpot: NSPoint(x: 11, y: 11))
    }()
}

final class OverlayController: NSObject {
    let panel = OverlayPanel()
    private let model: GhostModel
    private let settings: Settings
    private let host: NSHostingView<GhostView>
    private let dragView = DragCatcherView()
    private var bag = Set<AnyCancellable>()
    /// The HUD and the keyboard ghost are different sizes and each keep their own position.
    private var showsHUD = false
    /// Set while we move the panel ourselves, so the move isn't taken for the user's.
    private var isPlacing = false
    /// Scale and window size when a drag of the corner handle began.
    private var resizeStart: (scale: Double, size: CGSize)?
    /// No keyboard for a while and Hide When Unplugged is on: keep the ghost off screen.
    private var isUnplugged = false
    private var unplugTimer: Timer?
    /// Wait this long before hiding, so a replug or a firmware flash doesn't make it flicker.
    private static let unplugDelay: TimeInterval = 2

    /// 3.0 is about life-size on a large desktop monitor.
    static let scaleRange: ClosedRange<Double> = 0.5...3.0

    init(model: GhostModel, settings: Settings) {
        self.model = model
        self.settings = settings
        host = NSHostingView(rootView: GhostView(model: model, settings: settings))
        super.init()

        // The window size is driven by us, not by SwiftUI's preferred size.
        host.sizingOptions = []

        let container = NSView(frame: NSRect(origin: .zero, size: panel.frame.size))
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]
        dragView.frame = container.bounds
        dragView.autoresizingMask = [.width, .height]
        dragView.isHidden = true
        container.addSubview(host)
        container.addSubview(dragView)
        panel.contentView = container

        dragView.onDoubleClick = { [weak self] in self?.model.isEditing = false }
        dragView.onScroll = { [weak self] event in self?.resize(with: event) }
        dragView.onResizeBegan = { [weak self] in
            guard let self else { return }
            self.resizeStart = (self.settings.scale, self.panel.frame.size)
        }
        dragView.onResizeMoved = { [weak self] dx, dy in self?.resize(dx: dx, dy: dy) }
        dragView.onResizeEnded = { [weak self] in self?.resizeStart = nil }

        showsHUD = GhostView.showsHUD(model: model, settings: settings)
        carryOverOldPositions()
        applySize()
        applyVisible(settings.ghostVisible)

        settings.$scale.dropFirst().removeDuplicates()
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.applySize() }
            }
            .store(in: &bag)
        model.$geometry.dropFirst().map(\.id).removeDuplicates()
            .sink { [weak self] _ in
                // @Published fires before the value is stored; read it on the next turn.
                DispatchQueue.main.async { self?.applySize() }
            }
            .store(in: &bag)
        settings.$ghostVisible.dropFirst().removeDuplicates()
            .sink { [weak self] in self?.applyVisible($0) }
            .store(in: &bag)
        model.$connection.map { $0 == .searching }.removeDuplicates()
            .sink { [weak self] searching in self?.keyboardPresenceChanged(present: !searching) }
            .store(in: &bag)
        settings.$hideWhenUnplugged.dropFirst().removeDuplicates()
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.keyboardPresenceChanged(present: self?.model.connection != .searching) }
            }
            .store(in: &bag)
        model.$isEditing.dropFirst().removeDuplicates()
            .sink { [weak self] in self?.applyEditing($0) }
            .store(in: &bag)
        model.$isPeeking.dropFirst().removeDuplicates()
            .sink { [weak self] peeking in
                guard let self else { return }
                DispatchQueue.main.async { self.updatePresentation() }
                if peeking { self.panel.orderFrontRegardless() } else { self.applyVisible(self.settings.ghostVisible) }
            }
            .store(in: &bag)
        settings.$displayMode.dropFirst().removeDuplicates()
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.updatePresentation() }
            }
            .store(in: &bag)

        NotificationCenter.default.addObserver(
            self, selector: #selector(panelDidMove), name: NSWindow.didMoveNotification, object: panel)
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    // MARK: Anchors

    /// Where the window on screen now (the keyboard ghost or the HUD) sits.
    var placement: Placement {
        get { (showsHUD ? settings.hudPlacement : settings.placement) ?? (showsHUD ? .hudDefault : .ghostDefault) }
        set {
            if showsHUD { settings.hudPlacement = newValue } else { settings.placement = newValue }
        }
    }

    /// Hang the ghost from one of the nine places on its screen.
    func setAnchor(_ anchor: ScreenAnchor) {
        placement = .at(anchor)
        place()
    }

    func resetPosition() {
        settings.placement = nil
        settings.hudPlacement = nil
        place()
    }

    /// The connected screens, as the menu lists them: the display's UUID and its name.
    var screens: [(id: String, name: String)] {
        let names = NSScreen.screens.map(\.localizedName)
        return NSScreen.screens.enumerated().map { index, screen in
            // Two monitors of the same model: tell them apart by number.
            let twins = names.filter { $0 == names[index] }.count > 1
            let number = names[...index].filter { $0 == names[index] }.count
            return (Self.id(of: screen), twins ? "\(names[index]) (\(number))" : names[index])
        }
    }

    /// The screen the ghost sticks to; nil is the main display. The choice is kept while that
    /// screen is disconnected: the ghost waits on the main display, at the same anchor, and goes
    /// back when the screen returns.
    func setScreen(id: String?) {
        settings.screenID = id
        settings.screenName = screens.first { $0.id == id }?.name
        place()
    }

    private static func id(of screen: NSScreen) -> String {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue(),
              let text = CFUUIDCreateString(nil, uuid) else { return screen.localizedName }
        return text as String
    }

    /// The preferred screen when it is connected, otherwise the one with the menu bar.
    private var targetScreen: NSScreen? {
        let all = NSScreen.screens
        guard !all.isEmpty else { return nil }
        return all[ScreenChoice.index(preferred: settings.screenID, connected: all.map(Self.id))]
    }

    /// A screen's usable area in the top-left coordinates placements are in.
    private static func area(of screen: NSScreen) -> CGRect {
        let visible = screen.visibleFrame
        return CGRect(x: visible.minX, y: 0, width: visible.width, height: visible.height)
    }

    /// Put the panel where its placement says, on the screen it belongs to.
    private func place() {
        guard let screen = targetScreen else { return }
        let size = panel.frame.size
        let corner = placement.clampedOrigin(in: Self.area(of: screen), size: size)
        let origin = NSPoint(x: corner.x, y: screen.visibleFrame.maxY - corner.y - size.height)
        Log.debug("Placing ghost at \(placement.anchor.rawValue) on \(screen.localizedName): \(origin)")
        isPlacing = true
        panel.setFrameOrigin(origin)
        isPlacing = false
    }

    /// Take the panel's frame (after a drag, a resize in edit mode or Move to Pointer) as the
    /// placement, and the screen it was moved onto as the screen to stick to.
    private func adoptFrame() {
        let frame = panel.frame
        guard let screen = Self.screen(under: frame) ?? targetScreen else { return }
        placement = Self.placement(of: frame, on: screen)
        // Only a move onto another screen is a choice of screen: moving the ghost about on the
        // laptop's display while the monitor is away must not forget the monitor.
        if screen != targetScreen {
            settings.screenID = Self.id(of: screen)
            settings.screenName = screen.localizedName
        }
    }

    private static func screen(under frame: NSRect) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(NSPoint(x: frame.midX, y: frame.midY), $0.frame, false) }
    }

    private static func placement(of frame: NSRect, on screen: NSScreen) -> Placement {
        let local = CGRect(x: frame.minX, y: screen.visibleFrame.maxY - frame.maxY, width: frame.width, height: frame.height)
        return .nearest(to: local, in: area(of: screen))
    }

    /// Versions up to 0.7.1 saved screen coordinates. Turn them into placements once, so an
    /// update leaves the ghost where it was.
    private func carryOverOldPositions() {
        if settings.placement == nil, let origin = settings.windowOrigin {
            let size = GhostMetrics(scale: settings.scale, geometry: model.geometry).contentSize
            let frame = NSRect(origin: origin, size: size)
            if let screen = Self.screen(under: frame) {
                settings.placement = Self.placement(of: frame, on: screen)
                if screen != NSScreen.screens.first, settings.screenID == nil {
                    settings.screenID = Self.id(of: screen)
                    settings.screenName = screen.localizedName
                }
            }
        }
        if settings.hudPlacement == nil, let origin = settings.hudOrigin {
            let frame = NSRect(origin: origin, size: HUDMetrics(scale: settings.scale).contentSize)
            if let screen = Self.screen(under: frame) {
                settings.hudPlacement = Self.placement(of: frame, on: screen)
            }
        }
        settings.windowOrigin = nil
        settings.hudOrigin = nil
    }

    /// Switch the panel between the keyboard ghost and the HUD: new size, and that one's own position.
    private func updatePresentation() {
        let hud = GhostView.showsHUD(model: model, settings: settings)
        guard hud != showsHUD else { return }
        showsHUD = hud
        isPlacing = true
        panel.setContentSize(GhostView.contentSize(model: model, settings: settings))
        isPlacing = false
        place()
        panel.invalidateCursorRects(for: dragView)
        Log.debug("Ghost now shows the \(hud ? "HUD" : "keyboard") at \(panel.frame)")
    }

    // MARK: Modes

    private func applyEditing(_ editing: Bool) {
        panel.ignoresMouseEvents = !editing
        dragView.isHidden = !editing
        if editing {
            panel.orderFrontRegardless()
            panel.invalidateCursorRects(for: dragView)
        } else {
            resizeStart = nil
            place() // a ghost left close to the middle of the screen snaps to it
            if !settings.ghostVisible || isUnplugged { panel.orderOut(nil) }
        }
    }

    private func applyVisible(_ visible: Bool) {
        if (visible && !isUnplugged) || model.isEditing || model.isPeeking {
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func keyboardPresenceChanged(present: Bool) {
        unplugTimer?.invalidate()
        unplugTimer = nil
        if present || !settings.hideWhenUnplugged {
            guard isUnplugged else { return }
            isUnplugged = false
            Log.debug("Keyboard back: showing the ghost")
            applyVisible(settings.ghostVisible)
            return
        }
        guard !isUnplugged else { return }
        unplugTimer = Timer.scheduledTimer(withTimeInterval: Self.unplugDelay, repeats: false) { [weak self] _ in
            guard let self, self.model.connection == .searching, self.settings.hideWhenUnplugged else { return }
            self.isUnplugged = true
            Log.debug("No keyboard: hiding the ghost")
            self.applyVisible(self.settings.ghostVisible)
        }
    }

    // MARK: Size & position

    /// Centre the ghost on the mouse pointer, kept inside that screen. Shows it if it was hidden.
    func snapToPointer() {
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(pointer, $0.frame, false) }) ?? NSScreen.main
        else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        var origin = NSPoint(x: pointer.x - size.width / 2, y: pointer.y - size.height / 2)
        origin.x = min(max(origin.x, visible.minX), max(visible.minX, visible.maxX - size.width)).rounded()
        origin.y = min(max(origin.y, visible.minY), max(visible.minY, visible.maxY - size.height)).rounded()
        isPlacing = true
        panel.setFrameOrigin(origin)
        isPlacing = false
        adoptFrame()
        Log.debug("Ghost snapped to pointer at \(origin) on \(screen.localizedName)")
        if !settings.ghostVisible { settings.ghostVisible = true }
        applyVisible(settings.ghostVisible)
    }

    private func applySize() {
        let size = GhostView.contentSize(model: model, settings: settings)
        isPlacing = true
        if model.isEditing {
            // Keep the top-left corner fixed, so the corner handle stays under the pointer.
            var frame = panel.frame
            frame.origin.y = frame.maxY - size.height
            frame.size = size
            panel.setFrame(frame, display: true)
        } else {
            panel.setContentSize(size)
        }
        isPlacing = false
        if model.isEditing { adoptFrame() } else { place() }
        panel.invalidateCursorRects(for: dragView)
    }

    private func resize(with event: NSEvent) {
        let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY * 0.004 : event.scrollingDeltaY * 0.05
        guard delta != 0 else { return }
        let next = min(max(settings.scale + Double(delta), Self.scaleRange.lowerBound), Self.scaleRange.upperBound)
        settings.scale = (next * 100).rounded() / 100
    }

    /// The corner handle was dragged this far from where it was picked up.
    private func resize(dx: CGFloat, dy: CGFloat) {
        guard let start = resizeStart, start.size.width > 0, start.size.height > 0 else { return }
        let byWidth = Double((start.size.width + dx) / start.size.width)
        let byHeight = Double((start.size.height + dy) / start.size.height)
        // Follow whichever way the pointer has gone further.
        let factor = abs(byWidth - 1) >= abs(byHeight - 1) ? byWidth : byHeight
        let next = min(max(start.scale * factor, Self.scaleRange.lowerBound), Self.scaleRange.upperBound)
        settings.scale = (next * 100).rounded() / 100
    }

    @objc private func panelDidMove(_ note: Notification) {
        // Only the user's own drag in edit mode moves the ghost to a new place.
        guard !isPlacing, model.isEditing else { return }
        adoptFrame()
    }

    @objc private func screensChanged(_ note: Notification) {
        Log.debug("Screens changed: \(NSScreen.screens.map(\.localizedName))")
        place()
    }
}
