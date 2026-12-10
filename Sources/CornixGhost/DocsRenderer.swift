import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Renders the README screenshots and demo-video frames **offscreen** with the real
/// views, over a synthetic backdrop. Nothing is captured from the screen, so no real
/// windows or desktop content can end up in the docs.
///
///   CornixGhost --render-docs <dir> [--layout voyager:Pm0KL/or7RDr] [--no-video]
@MainActor
enum DocsRenderer {
    static let canvas = CGSize(width: 900, height: 430)
    static let fps = 30.0

    static func run(outputDirectory: URL, layoutInput: String, video: Bool) async throws {
        guard let ref = LayoutRef(userInput: layoutInput) else { throw LayoutError.server("Bad layout \(layoutInput)") }
        let (layout, source) = try await LayoutStore.load(ref)
        print("Layout \(layout.title) \(layout.revision.hashId) from \(source)")

        let fm = FileManager.default
        try fm.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

        let defaults = UserDefaults(suiteName: "cornix-ghost-docs")!
        defaults.removePersistentDomain(forName: "cornix-ghost-docs")
        let settings = Settings(defaults: defaults)
        settings.scale = 1.35
        settings.opacity = 0.94
        settings.dimWhenIdle = false
        settings.showTrackball = true

        let model = GhostModel(settings: settings)
        model.apply(layout: layout)
        model.connection = .connected
        let script = DemoScript.standard

        // Screenshots
        let shots: [(String, TimeInterval)] = [
            ("overview", 1.18),
            ("layer-hold", 3.66),
            ("trackball", 6.15),
            ("drag-scroll", 8.05),
            ("light-show", 13.9),
            ("light-show-layers", 18.15),
            ("hud", 22.0),
        ]
        for (name, t) in shots {
            script.apply(at: t, to: model, settings: settings)
            try write(render(model, settings, caption: nil), to: outputDirectory.appendingPathComponent("\(name).png"))
            print("wrote \(name).png")
        }

        // The same moments with the Navigator trackpad instead of the trackball.
        settings.navigatorModule = .trackpad
        let padShots: [(String, TimeInterval, Bool)] = [
            ("trackpad", 6.15, false),
            ("trackpad-scroll", 8.05, false),
            ("trackpad-tap", 6.15, true),
            ("trackpad-middle", 6.15, false),
        ]
        for (name, t, tap) in padShots {
            script.apply(at: t, to: model, settings: settings)
            settings.trackballSide = name == "trackpad-middle" ? .middle : .right
            if tap, let now = model.renderDate {
                model.trackball.state.lastTap = now.addingTimeInterval(-0.12)
            }
            try write(render(model, settings, caption: nil), to: outputDirectory.appendingPathComponent("\(name).png"))
            print("wrote \(name).png")
        }
        settings.navigatorModule = .trackball
        settings.trackballSide = .right
        script.apply(at: 0.2, to: model, settings: settings)
        model.isEditing = true
        try write(render(model, settings, caption: nil), to: outputDirectory.appendingPathComponent("edit-mode.png"))
        model.isEditing = false
        print("wrote edit-mode.png")

        // The Shortcuts window, all on Hyper, in both appearances.
        settings.shortcuts = Settings.defaultShortcuts.mapValues(\.onHyper)
        for (name, appearance) in [("shortcuts", NSAppearance.Name.aqua), ("shortcuts-dark", .darkAqua)] {
            try write(renderShortcuts(settings, appearance: appearance), to: outputDirectory.appendingPathComponent("\(name).png"))
            print("wrote \(name).png")
        }

        // Video frames
        guard video else { return }
        let frames = outputDirectory.appendingPathComponent("frames", isDirectory: true)
        try? fm.removeItem(at: frames)
        try fm.createDirectory(at: frames, withIntermediateDirectories: true)
        let count = Int(script.duration * fps)
        for i in 0..<count {
            let t = Double(i) / fps
            script.apply(at: t, to: model, settings: settings)
            let image = render(model, settings, caption: script.caption(at: t))
            try write(image, to: frames.appendingPathComponent(String(format: "frame-%04d.png", i)))
            if i % 60 == 0 { print("frame \(i)/\(count)") }
        }
        print("wrote \(count) frames")
    }

    private static func render(_ model: GhostModel, _ settings: Settings, caption: String?) -> CGImage? {
        let renderer = ImageRenderer(content: DocsScene(model: model, settings: settings, caption: caption))
        renderer.scale = 2
        return renderer.cgImage
    }

    /// Draws the Shortcuts window's view into a bitmap through AppKit's own drawing (the buttons are
    /// AppKit controls, which ImageRenderer leaves blank). The window is never ordered on screen.
    private static func renderShortcuts(_ settings: Settings, appearance: NSAppearance.Name) -> CGImage? {
        let recorder = ShortcutRecorder(settings: settings, pause: { _ in })
        let host = NSHostingView(rootView: ShortcutsView(settings: settings, recorder: recorder, failed: { [] }))
        host.appearance = NSAppearance(named: appearance)
        let size = host.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        guard let rep else { return nil }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        (appearance == .darkAqua ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.95, alpha: 1)).setFill()
        NSRect(origin: .zero, size: size).fill()
        NSGraphicsContext.restoreGraphicsState()
        NSAppearance(named: appearance)?.performAsCurrentDrawingAppearance {
            host.cacheDisplay(in: host.bounds, to: rep)
        }
        return rep.cgImage
    }

    private static func write(_ image: CGImage?, to url: URL) throws {
        guard let image,
              let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw LayoutError.server("Could not render \(url.lastPathComponent)")
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { throw LayoutError.server("Could not write \(url.path)") }
    }
}

// MARK: - Scene

/// A made-up desktop: gradient wallpaper and an abstract "editor" window with
/// placeholder bars instead of text, so the ghost's transparency is visible.
private struct DocsScene: View {
    let model: GhostModel
    let settings: Settings
    let caption: String?

    var body: some View {
        let size = DocsRenderer.canvas
        let ghost = GhostView.contentSize(model: model, settings: settings)

        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(red: 0.10, green: 0.11, blue: 0.24), Color(red: 0.05, green: 0.27, blue: 0.33)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .fill(Color(red: 0.55, green: 0.35, blue: 0.95).opacity(0.35))
                .frame(width: 420, height: 420)
                .blur(radius: 90)
                .offset(x: 560, y: -160)

            FakeWindow()
                .frame(width: 560, height: 236)
                .offset(x: 64, y: 22)

            GhostView(model: model, settings: settings)
                .offset(x: (size.width - ghost.width) / 2, y: size.height - ghost.height - 14)

            if let caption {
                Text(caption)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .offset(x: 690 - CGFloat(caption.count) * 3.5, y: 30)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .environment(\.colorScheme, .dark)
    }
}

private struct FakeWindow: View {
    private let rows: [(CGFloat, CGFloat, Color)] = [
        (0, 0.42, .purple), (1, 0.6, .gray), (1, 0.35, .teal), (2, 0.5, .gray), (2, 0.2, .orange),
        (1, 0.55, .gray), (0, 0.3, .purple), (1, 0.48, .gray), (2, 0.62, .teal), (2, 0.28, .gray),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(white: 0.12).opacity(0.96))
                .shadow(color: .black.opacity(0.5), radius: 18, y: 8)
            HStack(spacing: 7) {
                Circle().fill(Color(red: 1, green: 0.37, blue: 0.34)).frame(width: 11, height: 11)
                Circle().fill(Color(red: 1, green: 0.74, blue: 0.18)).frame(width: 11, height: 11)
                Circle().fill(Color(red: 0.16, green: 0.79, blue: 0.26)).frame(width: 11, height: 11)
            }
            .padding(12)
            VStack(alignment: .leading, spacing: 9) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(row.2.opacity(row.2 == .gray ? 0.35 : 0.55))
                        .frame(width: 540 * row.1, height: 8)
                        .padding(.leading, row.0 * 22)
                }
            }
            .padding(.top, 44)
            .padding(.leading, 26)
        }
    }
}

// MARK: - Scripted demo

/// A deterministic little performance: type, hold a layer key, roll the trackball,
/// drag-scroll, use the arrow layer, then switch to the light show.
/// Key indices refer to the Voyager layout used for the docs.
struct DemoScript {
    enum Event {
        case layer(Int)
        case down(Int)
        case up(Int)
        case mode(DisplayMode)
    }

    struct Segment {
        enum Kind { case move, scroll }
        let kind: Kind
        let start: TimeInterval
        let end: TimeInterval
    }

    var events: [(TimeInterval, Event)]
    var trackball: [Segment]
    var captions: [(TimeInterval, String)]
    var duration: TimeInterval

    func caption(at t: TimeInterval) -> String? {
        captions.last { $0.0 <= t }?.1
    }

    func apply(at t: TimeInterval, to model: GhostModel, settings: Settings) {
        let base = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let now = base.addingTimeInterval(t)

        var layer = 0
        var pressed: [Int: Int] = [:]
        var released: [Int: Date] = [:]
        var lights: [LightEvent] = []
        var mode = DisplayMode.full

        for (time, event) in events where time <= t {
            let at = base.addingTimeInterval(time)
            switch event {
            case .layer(let l): layer = l
            case .down(let i):
                pressed[i] = layer
                lights.append(LightEvent(index: i, layer: layer, time: at))
            case .up(let i):
                pressed[i] = nil
                released[i] = at
            case .mode(let m): mode = m
            }
        }

        settings.displayMode = mode
        model.renderDate = now
        model.currentLayer = layer
        model.pressed = pressed
        model.releasedAt = released
        model.lightEvents = lights.filter { now.timeIntervalSince($0.time) < GhostModel.lightEventLifetime }
        model.isActive = true

        var ball = TrackballState()
        ball.seen = true
        ball.scrollArmed = pressed.keys.contains(16) && layer == 3
        if let seg = trackball.last(where: { $0.start <= t }) {
            let local = min(t, seg.end) - seg.start
            switch seg.kind {
            case .move:
                let angle = local * 2.6 - .pi / 2
                ball.mode = .moving
                ball.direction = CGVector(dx: cos(angle), dy: sin(angle))
                ball.speed = 0.75
            case .scroll:
                ball.mode = .scrolling
                ball.direction = CGVector(dx: 0, dy: sin(local * 4.5) >= 0 ? 1 : -1)
                ball.speed = 0.6
            }
            ball.lastActivity = base.addingTimeInterval(min(t, seg.end))
            // Trackpad: where the finger is, and where it just was.
            ball.trail = (0..<TrackballState.trailLength).reversed().map {
                Self.touch(seg.kind, at: max(0, local - Double($0) / 30))
            }
            ball.touch = ball.trail.last ?? .zero
        }
        model.trackball.state = ball
    }

    /// A finger path on the trackpad that matches the trackball's rolling direction.
    static func touch(_ kind: Segment.Kind, at local: TimeInterval) -> CGPoint {
        switch kind {
        case .move:
            let angle = local * 2.6
            return CGPoint(x: 0.5 * cos(angle - .pi), y: 0.5 * sin(angle - .pi))
        case .scroll:
            return CGPoint(x: 0, y: -0.45 * cos(local * 4.5))
        }
    }

    static var standard: DemoScript {
        var events: [(TimeInterval, Event)] = []
        func tap(_ index: Int, at t: TimeInterval, hold: TimeInterval = 0.1) {
            events.append((t, .down(index)))
            events.append((t + hold, .up(index)))
        }

        // "hello world" on the base layer
        let hello = [38, 9, 41, 41, 35, 50, 8, 35, 10, 41, 15]
        for (n, key) in hello.enumerated() { tap(key, at: 0.6 + Double(n) * 0.17) }

        // Hold Backspace (hold = Sym+Num) and type 7 8 9 +
        events.append((3.0, .down(51)))
        events.append((3.05, .layer(1)))
        for (n, key) in [32, 33, 34, 41].enumerated() { tap(key, at: 3.4 + Double(n) * 0.22, hold: 0.12) }
        events.append((4.6, .up(51)))
        events.append((4.6, .layer(0)))

        // Roll the trackball: auto-mouse layer kicks in
        events.append((5.05, .layer(3)))
        // Hold drag-scroll and scroll
        events.append((7.2, .down(16)))
        events.append((8.8, .up(16)))
        events.append((9.4, .layer(0)))

        // Hold "." (hold = Brd+Sys) for arrows
        events.append((9.8, .down(47)))
        events.append((9.85, .layer(2)))
        for (n, key) in [39, 40, 41, 34].enumerated() { tap(key, at: 10.2 + Double(n) * 0.2, hold: 0.12) }
        events.append((11.2, .up(47)))
        events.append((11.2, .layer(0)))

        // Light show
        events.append((11.8, .mode(.lightShow)))
        let melody = [13, 14, 15, 16, 40, 41, 42, 25, 50, 3, 28, 9, 34, 21, 46, 18, 49, 0, 31, 24, 51, 15, 40]
        for (n, key) in melody.enumerated() { tap(key, at: 12.0 + Double(n) * 0.14, hold: 0.09) }
        tap(15, at: 15.4, hold: 0.25)
        tap(40, at: 15.4, hold: 0.25)
        tap(25, at: 15.4, hold: 0.25)
        tap(50, at: 15.4, hold: 0.25)

        // Light Show + Off-Base Layers: lights on the base layer, the layer ghosts in when held
        events.append((16.6, .mode(.lightShowLayers)))
        for (n, key) in [38, 9, 41, 35].enumerated() { tap(key, at: 16.8 + Double(n) * 0.15) }
        events.append((17.5, .down(51)))
        events.append((17.55, .layer(1)))
        for (n, key) in [32, 33, 34, 38, 39, 40, 44, 45, 46].enumerated() {
            tap(key, at: 17.8 + Double(n) * 0.16, hold: 0.1)
        }
        events.append((19.4, .up(51)))
        events.append((19.4, .layer(0)))
        for (n, key) in [13, 14, 15, 16].enumerated() { tap(key, at: 19.7 + Double(n) * 0.14) }

        // HUD: only the layer name, switching as layer keys are held
        events.append((21.0, .mode(.hud)))
        events.append((21.6, .down(51)))
        events.append((21.65, .layer(1)))
        events.append((22.6, .up(51)))
        events.append((22.6, .layer(0)))
        events.append((23.1, .down(47)))
        events.append((23.15, .layer(2)))
        events.append((24.1, .up(47)))
        events.append((24.1, .layer(0)))

        events.sort { $0.0 < $1.0 }
        return DemoScript(
            events: events,
            trackball: [
                Segment(kind: .move, start: 5.0, end: 7.0),
                Segment(kind: .scroll, start: 7.3, end: 8.6),
            ],
            captions: [
                (0.0, "Typing on the base layer"),
                (2.9, "Hold ⌫ → Sym+Num layer"),
                (4.9, "Trackball → Mouse layer"),
                (7.15, "Hold Scroll + roll = scrolling"),
                (9.7, "Hold . → arrows layer"),
                (11.7, "Light Show mode"),
                (16.55, "Light Show + Off-Base Layers"),
                (20.95, "HUD: just the layer name"),
            ],
            duration: 25.0
        )
    }
}
