import AppKit
import Combine
import IOKit.hid

/// What the Navigator module (trackball or trackpad) is doing right now.
struct TrackballState: Equatable {
    enum Mode { case idle, moving, scrolling, tapping }
    enum Tap { case primary, secondary }

    var mode: Mode = .idle
    /// Unit vector of the recent motion (screen coordinates, y grows downwards).
    var direction = CGVector(dx: 0, dy: -1)
    /// 0...1, smoothed.
    var speed: CGFloat = 0
    var lastActivity = Date.distantPast
    /// A drag-scroll key is held, so motion turns into scrolling.
    var scrollArmed = false
    /// Any trackball activity seen since launch.
    var seen = false

    // Trackpad: the host only gets relative motion, so the finger position is integrated
    // from it, starting in the middle of the pad on each new touch.
    /// Finger position on the pad, -1...1 on both axes (y grows downwards).
    var touch = CGPoint.zero
    /// Recent finger positions, oldest first (the last one is `touch`).
    var trail: [CGPoint] = []
    /// The last tap (a click from the module or a mouse key while on the mouse layer).
    var lastTap = Date.distantPast
    var tap = Tap.primary

    static let trailLength = 14
    /// How far the finger stays from the pad's edge.
    static let touchLimit: CGFloat = 0.78
}

/// Trackball state lives in its own object so 100+ Hz mouse events only redraw the
/// trackball widget, not the whole keyboard. Updates are coalesced to ~30 Hz.
final class TrackballModel: ObservableObject {
    @Published var state = TrackballState()

    var clock: () -> Date = Date.init
    private var pending = CGVector.zero
    private var pendingScroll = CGVector.zero
    private var timer: Timer?

    func moved(dx: CGFloat, dy: CGFloat) {
        pending.dx += dx
        pending.dy += dy
        startTimer()
    }

    func scrolled(dx: CGFloat, dy: CGFloat) {
        pendingScroll.dx += dx
        pendingScroll.dy += dy
        startTimer()
    }

    /// A finger seen at an absolute spot (0...1 on both axes), from a touchpad in
    /// precision-touchpad mode. `fingers` is the number of fingers on the pad.
    func touched(x: CGFloat, y: CGFloat, fingers: Int) {
        let now = clock()
        var s = state
        let p = CGPoint(x: min(1, max(-1, x * 2 - 1)), y: min(1, max(-1, y * 2 - 1)))
        if now.timeIntervalSince(s.lastActivity) > 0.3 { s.trail = [] }
        if let last = s.trail.last {
            let v = CGVector(dx: p.x - last.x, dy: p.y - last.y)
            let mag = hypot(v.dx, v.dy)
            if mag > 0.002 {
                s.direction = CGVector(dx: v.dx / mag, dy: v.dy / mag)
                s.speed = min(1, s.speed * 0.5 + min(1, mag / 0.08) * 0.5)
            }
        }
        s.mode = fingers >= 2 || s.scrollArmed ? .scrolling : .moving
        s.touch = p
        s.trail.append(p)
        if s.trail.count > TrackballState.trailLength { s.trail.removeFirst(s.trail.count - TrackballState.trailLength) }
        s.lastActivity = now
        s.seen = true
        state = s
        startTimer()
    }

    func tapped(_ tap: TrackballState.Tap) {
        var s = state
        let now = clock()
        if s.mode == .idle { s.mode = .tapping }
        s.lastTap = now
        s.tap = tap
        s.lastActivity = now
        s.seen = true
        state = s
        startTimer()
    }

    func setScrollArmed(_ armed: Bool) {
        if state.scrollArmed != armed { state.scrollArmed = armed }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.flush() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        flush()
    }

    private func flush() {
        let now = clock()
        var s = state
        let scroll = pendingScroll
        let move = pending
        pending = .zero
        pendingScroll = .zero

        if abs(scroll.dx) + abs(scroll.dy) > 0.01 {
            s.mode = .scrolling
            apply(scroll, magnitudeScale: 12, to: &s, now: now)
        } else if abs(move.dx) + abs(move.dy) > 0.5 {
            s.mode = s.scrollArmed ? .scrolling : .moving
            apply(move, magnitudeScale: 40, to: &s, now: now)
        } else {
            s.speed *= 0.8
            if now.timeIntervalSince(s.lastActivity) > 1.2 {
                s.mode = .idle
                s.speed = 0
                timer?.invalidate()
                timer = nil
            }
        }
        if s != state { state = s }
    }

    private func apply(_ v: CGVector, magnitudeScale: CGFloat, to s: inout TrackballState, now: Date) {
        let mag = hypot(v.dx, v.dy)
        guard mag > 0 else { return }
        let unit = CGVector(dx: v.dx / mag, dy: v.dy / mag)
        moveTouch(unit, strength: min(1, mag / magnitudeScale), in: &s, now: now)
        let blended = CGVector(dx: s.direction.dx * 0.45 + unit.dx * 0.55, dy: s.direction.dy * 0.45 + unit.dy * 0.55)
        let bm = max(hypot(blended.dx, blended.dy), 0.001)
        s.direction = CGVector(dx: blended.dx / bm, dy: blended.dy / bm)
        s.speed = min(1, s.speed * 0.5 + min(1, mag / magnitudeScale) * 0.5)
        s.lastActivity = now
        s.seen = true
    }

    /// A pause in the motion means the finger was lifted: the next touch starts in the middle.
    private func moveTouch(_ unit: CGVector, strength: CGFloat, in s: inout TrackballState, now: Date) {
        if now.timeIntervalSince(s.lastActivity) > 0.3 {
            s.touch = .zero
            s.trail = []
        }
        let step = 0.05 + 0.13 * strength
        let limit = TrackballState.touchLimit
        s.touch = CGPoint(x: min(limit, max(-limit, s.touch.x + unit.dx * step)),
                          y: min(limit, max(-limit, s.touch.y + unit.dy * step)))
        s.trail.append(s.touch)
        if s.trail.count > TrackballState.trailLength { s.trail.removeFirst(s.trail.count - TrackballState.trailLength) }
    }
}

/// Feeds Navigator motion (trackball or trackpad, both report as the keyboard's mouse)
/// and clicks into a `TrackballModel`.
///
/// - Precise (opt-in): reads the ZSA keyboard's own mouse HID interface, so only the
///   Navigator (and mouse keys) count. macOS requires Input Monitoring for this.
/// - Heuristic (default, no permission): watches system mouse and scroll events and
///   counts them while the keyboard is on its mouse layer or a drag-scroll key is held.
///   Navigator's auto-mouse layer makes this accurate in practice.
final class TrackballMonitor {
    weak var model: TrackballModel?
    /// Asked for every heuristic event: should it count as trackball activity?
    var shouldAttributeSystemEvent: () -> Bool = { false }

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var manager: IOHIDManager?
    private(set) var isPrecise = false
    /// Digitizer state for a touchpad in precision-touchpad mode.
    private var firstFinger: IOHIDElementCookie?
    private var contactCount = 0
    private var absolute = CGPoint(x: 0.5, y: 0.5)

    /// The ZSA keyboard has a Navigator trackpad: it shows up as a touch pad (digitizer
    /// page, Touch Pad usage) next to the keyboard. Listing devices needs no permission.
    static var trackpadAttached: Bool {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [
            kIOHIDVendorIDKey: OryxHID.vendorID,
            kIOHIDPrimaryUsagePageKey: kHIDPage_Digitizer,
            kIOHIDPrimaryUsageKey: kHIDUsage_Dig_TouchPad,
        ]
        IOHIDManagerSetDeviceMatching(m, matching as CFDictionary)
        let count = (IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice>)?.count ?? 0
        return count > 0
    }

    static var inputMonitoringGranted: Bool {
        IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
    }

    /// Shows the system prompt the first time; returns whether access is granted.
    @discardableResult
    static func requestInputMonitoring() -> Bool {
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
    }

    func start() {
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged, .scrollWheel,
                                           .leftMouseDown, .rightMouseDown]
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    func setPrecise(_ enabled: Bool) {
        if enabled { startPrecise() } else { stopPrecise() }
    }

    /// ZSA's Navigator companion app reads the trackpad and posts the pointer events itself.
    static let companionBundleID = "io.zsa.navigator"
    private var companionPIDs: [pid_t: Bool] = [:]
    /// The last pointer event posted by the companion app.
    private(set) var lastCompanionEvent = Date.distantPast

    /// Whether `pid` is ZSA's Navigator app (cached; a pid is checked once).
    private func isCompanion(_ pid: pid_t) -> Bool {
        guard pid > 0 else { return false }
        if let known = companionPIDs[pid] { return known }
        let match = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == Self.companionBundleID
        companionPIDs[pid] = match
        if match { Log.debug("Pointer events from ZSA Navigator app (pid \(pid))") }
        return match
    }

    static var companionRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: companionBundleID).isEmpty
    }

    private var debugCounts: [String: Int] = [:]
    private var debugFlush = Date()

    /// VG_DEBUG: a summary of pointer input once every two seconds, so the log stays readable.
    private func debugCount(_ key: String) {
        guard Log.enabled else { return }
        debugCounts[key, default: 0] += 1
        guard Date().timeIntervalSince(debugFlush) > 2 else { return }
        Log.debug("Pointer input: " + debugCounts.sorted { $0.key < $1.key }.map { "\($0.key) ×\($0.value)" }.joined(separator: ", "))
        debugCounts = [:]
        debugFlush = Date()
    }

    private func handle(_ event: NSEvent) {
        if Log.enabled, let cg = event.cgEvent {
            // Field 87 is the sending device's registry ID (undocumented, debug only).
            let sender = cg.getIntegerValueField(CGEventField(rawValue: 87)!)
            let pid = cg.getIntegerValueField(.eventSourceUnixProcessID)
            debugCount(String(format: "event type %d from 0x%llx pid %lld", event.type.rawValue, sender, pid))
        }
        let pid = event.cgEvent.map { pid_t($0.getIntegerValueField(.eventSourceUnixProcessID)) } ?? 0
        let fromCompanion = isCompanion(pid)
        if fromCompanion {
            lastCompanionEvent = Date()
        } else {
            guard !isPrecise, shouldAttributeSystemEvent() else { return }
        }
        switch event.type {
        case .scrollWheel:
            model?.scrolled(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY)
        case .leftMouseDown:
            model?.tapped(.primary)
        case .rightMouseDown:
            model?.tapped(.secondary)
        default:
            model?.moved(dx: event.deltaX, dy: event.deltaY)
        }
    }

    // MARK: Precise (HID mouse interface of the keyboard)

    private func startPrecise() {
        guard manager == nil else { return }
        guard Self.inputMonitoringGranted else {
            Log.debug("Precise Navigator: Input Monitoring not granted to this build")
            return
        }
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        // The trackball is a mouse interface. The trackpad is a touch pad whose interface also
        // carries a mouse collection, so match on any usage of the device, not just the primary one.
        let matching: [[String: Any]] = [
            [kIOHIDVendorIDKey: OryxHID.vendorID,
             kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Mouse],
            [kIOHIDVendorIDKey: OryxHID.vendorID,
             kIOHIDDeviceUsagePageKey: kHIDPage_Digitizer, kIOHIDDeviceUsageKey: kHIDUsage_Dig_TouchPad],
        ]
        IOHIDManagerSetDeviceMatchingMultiple(m, matching as CFArray)
        IOHIDManagerRegisterInputValueCallback(m, { ctx, _, _, value in
            guard let ctx else { return }
            Unmanaged<TrackballMonitor>.fromOpaque(ctx).takeUnretainedValue().handle(value)
        }, Unmanaged.passUnretained(self).toOpaque())
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        let result = IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        let devices = (IOHIDManagerCopyDevices(m) as? Set<IOHIDDevice>)?.count ?? 0
        manager = m
        isPrecise = result == kIOReturnSuccess && devices > 0
        Log.debug(String(format: "Precise Navigator: open 0x%08X, %d device(s)", UInt32(bitPattern: result), devices))
    }

    private func stopPrecise() {
        if let manager {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        }
        manager = nil
        isPrecise = false
    }

    private func handle(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let page = Int(IOHIDElementGetUsagePage(element))
        let usage = Int(IOHIDElementGetUsage(element))
        let raw = IOHIDValueGetIntegerValue(value)
        debugCount(String(format: "HID %x:%x%@", page, usage, IOHIDElementIsRelative(element) ? " rel" : " abs"))
        if !IOHIDElementIsRelative(element), page == kHIDPage_GenericDesktop || page == kHIDPage_Digitizer {
            if Date().timeIntervalSince(lastCompanionEvent) >= 1 {
                handleAbsolute(element, page: page, usage: usage, raw: raw)
            }
            return
        }
        // The companion app's own events already carry this motion.
        if Date().timeIntervalSince(lastCompanionEvent) < 1 { return }
        let v = CGFloat(raw)
        guard v != 0 else { return }
        switch (page, usage) {
        case (kHIDPage_GenericDesktop, kHIDUsage_GD_X): model?.moved(dx: v, dy: 0)
        case (kHIDPage_GenericDesktop, kHIDUsage_GD_Y): model?.moved(dx: 0, dy: v)
        case (kHIDPage_GenericDesktop, kHIDUsage_GD_Wheel): model?.scrolled(dx: 0, dy: v)
        case (kHIDPage_Consumer, kHIDUsage_Csmr_ACPan): model?.scrolled(dx: v, dy: 0)
        case (kHIDPage_Button, 1): model?.tapped(.primary)
        case (kHIDPage_Button, 2): model?.tapped(.secondary)
        default: break
        }
    }

    /// Precision-touchpad reports: absolute X and Y per finger, plus the number of fingers.
    /// Only the first finger moves the dot; two or more fingers mean scrolling.
    private func handleAbsolute(_ element: IOHIDElement, page: Int, usage: Int, raw: Int) {
        switch (page, usage) {
        case (kHIDPage_Digitizer, kHIDUsage_Dig_ContactCount):
            contactCount = raw
        case (kHIDPage_GenericDesktop, kHIDUsage_GD_X), (kHIDPage_GenericDesktop, kHIDUsage_GD_Y):
            guard let finger = IOHIDElementGetParent(element) else { return }
            let cookie = IOHIDElementGetCookie(finger)
            if firstFinger == nil { firstFinger = cookie }
            guard cookie == firstFinger, contactCount > 0 else { return }
            let lo = IOHIDElementGetLogicalMin(element)
            let hi = IOHIDElementGetLogicalMax(element)
            guard hi > lo else { return }
            let n = CGFloat(raw - lo) / CGFloat(hi - lo)
            if usage == kHIDUsage_GD_X {
                absolute.x = n
            } else {
                absolute.y = n
                // Y comes after X in each finger's report, so the point is complete here.
                model?.touched(x: absolute.x, y: absolute.y, fingers: contactCount)
            }
        default:
            break
        }
    }
}
