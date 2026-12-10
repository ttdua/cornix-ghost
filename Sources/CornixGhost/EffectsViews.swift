import SwiftUI

// MARK: - Light show

/// Only pressed keys show up: they flash in color, fade out, and send a ripple across
/// the board (like the QMK "splash" RGB effects).
struct LightShowView: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings
    let metrics: GhostMetrics

    static let fade: TimeInterval = 0.9
    static let rippleLifetime: TimeInterval = 1.2
    static let rippleSpeed: CGFloat = 7 // key units per second

    var body: some View {
        if let date = model.renderDate {
            canvas(at: date)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !model.isActive && model.pressed.isEmpty)) { context in
                canvas(at: context.date)
            }
        }
    }

    private func canvas(at now: Date) -> some View {
        let geometry = model.geometry
        let pressed = model.pressed
        let released = model.releasedAt
        let events = settings.lightShowRipples ? model.lightEvents : []
        let layers = model.layers
        let currentLayer = model.currentLayer
        let palette = settings.lightShowPalette
        let unit = metrics.unit

        struct Light {
            let rect: CGRect
            let intensity: Double
            let color: Color
            let legend: String?
        }

        func color(for index: Int, layer: Int) -> Color {
            if palette == .ledColors,
               let led = Color(ledHex: layers.first(where: { $0.position == layer })?.key(at: index)?.glowColor) {
                return led
            }
            guard let key = geometry.key(index) else { return .white }
            let hue = (Double(geometry.center(key).x / max(geometry.width, 1)) * 0.85
                + now.timeIntervalSinceReferenceDate * 0.07).truncatingRemainder(dividingBy: 1)
            return Color(hue: hue, saturation: 0.85, brightness: 1)
        }

        var lights: [Light] = []
        for key in geometry.keys {
            var intensity = 0.0
            var lightColor = Color.white
            var legend: String?

            if let layer = pressed[key.index] {
                intensity = 1
                lightColor = color(for: key.index, layer: layer)
                legend = KeyLabels.legend(forKeyAt: key.index, layer: layer, in: layers).main
            } else if let at = released[key.index] {
                let age = now.timeIntervalSince(at)
                if age >= 0 && age < Self.fade {
                    intensity = pow(1 - age / Self.fade, 1.6)
                    lightColor = color(for: key.index, layer: currentLayer)
                }
            }

            let center = geometry.center(key)
            for event in events where event.index != key.index {
                let age = now.timeIntervalSince(event.time)
                guard age >= 0, age < Self.rippleLifetime, let origin = geometry.key(event.index) else { continue }
                let o = geometry.center(origin)
                let distance = hypot(center.x - o.x, center.y - o.y)
                let radius = CGFloat(age) * Self.rippleSpeed
                let band = max(0, 1 - abs(distance - radius) / 0.9) * (1 - age / Self.rippleLifetime) * 0.55
                if band > intensity {
                    intensity = band
                    lightColor = color(for: event.index, layer: event.layer)
                }
            }

            if intensity > 0.02 {
                lights.append(Light(rect: metrics.rect(key), intensity: intensity, color: lightColor, legend: legend))
            }
        }

        return Canvas { context, _ in
            let radius = unit * 0.2
            context.drawLayer { glow in
                glow.addFilter(.blur(radius: unit * 0.35))
                for light in lights {
                    glow.fill(Path(roundedRect: light.rect.insetBy(dx: -unit * 0.05, dy: -unit * 0.05), cornerRadius: radius),
                              with: .color(light.color.opacity(light.intensity)))
                }
            }
            for light in lights {
                let path = Path(roundedRect: light.rect, cornerRadius: radius)
                context.fill(path, with: .color(light.color.opacity(light.intensity * 0.85)))
                if let legend = light.legend, !legend.isEmpty {
                    context.draw(
                        Text(legend)
                            .font(.system(size: unit * 0.34, weight: .bold, design: .rounded))
                            .foregroundColor(.black.opacity(0.8)),
                        at: CGPoint(x: light.rect.midX, y: light.rect.midY)
                    )
                }
            }
        }
        .frame(width: metrics.boardSize.width, height: metrics.boardSize.height)
    }
}

// MARK: - Trackball

/// The Navigator trackball: glows and points where the ball rolls; switches to a
/// scroll indicator while a drag-scroll key is held (or the ball is scrolling).
struct TrackballView: View {
    @ObservedObject var trackball: TrackballModel
    let radius: CGFloat
    let unit: CGFloat
    let renderDate: Date?
    /// Light show: stay invisible until the ball moves.
    let onlyWhenActive: Bool

    var body: some View {
        let state = trackball.state
        if let renderDate {
            ball(state, at: renderDate)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: state.mode == .idle)) { context in
                ball(state, at: context.date)
            }
        }
    }

    private func ball(_ s: TrackballState, at now: Date) -> some View {
        let age = now.timeIntervalSince(s.lastActivity)
        let activity = s.mode == .idle ? 0 : max(0, 1 - age / 1.0)
        let scrolling = s.scrollArmed || (s.mode == .scrolling && activity > 0)
        let accent = scrolling ? Color(red: 0.35, green: 0.85, blue: 1) : Color(red: 1, green: 0.62, blue: 0.25)
        let glow = scrolling ? max(activity, 0.55) : activity
        let angle = atan2(Double(s.direction.dx), Double(-s.direction.dy))
        let spot = CGSize(width: s.direction.dx * radius * 0.35 * (0.4 + s.speed),
                          height: s.direction.dy * radius * 0.35 * (0.4 + s.speed))

        return ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(white: 0.32), Color(white: 0.06)],
                                     center: .init(x: 0.38, y: 0.32), startRadius: 0, endRadius: radius * 1.3))
                .opacity(0.9)
            // Specular spot that rolls with the ball.
            Circle()
                .fill(Color.white.opacity(0.18 + 0.25 * glow))
                .frame(width: radius * 0.45, height: radius * 0.45)
                .blur(radius: radius * 0.08)
                .offset(spot)
            Circle()
                .strokeBorder(accent.opacity(0.25 + 0.7 * glow), lineWidth: 1.5)

            if scrolling {
                VStack(spacing: radius * 0.08) {
                    Image(systemName: "chevron.up")
                        .opacity(s.direction.dy > 0 ? 1 : 0.3)
                    Image(systemName: "chevron.down")
                        .opacity(s.direction.dy > 0 ? 0.3 : 1)
                }
                .font(.system(size: radius * 0.42, weight: .heavy))
                .foregroundColor(accent)
            } else if s.mode == .moving && activity > 0.05 {
                Image(systemName: "arrow.up")
                    .font(.system(size: radius * 0.62, weight: .heavy))
                    .foregroundColor(accent.opacity(0.4 + 0.6 * activity))
                    .rotationEffect(.radians(angle))
            }

            Text(scrolling ? "SCROLL" : "TRACKBALL")
                .font(.system(size: unit * 0.15, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundColor(accent.opacity(0.45 + 0.5 * glow))
                .fixedSize()
                .offset(y: radius + unit * 0.14)
        }
        .frame(width: radius * 2, height: radius * 2)
        .shadow(color: accent.opacity(0.85 * glow), radius: unit * 0.35 * glow)
        .opacity(onlyWhenActive ? glow : 1)
    }
}

// MARK: - Trackpad

/// The Navigator trackpad: a finger dot with a fading trail where the finger slides,
/// two fingers while scrolling, and a ripple on each tap.
struct TrackpadView: View {
    @ObservedObject var trackball: TrackballModel
    let radius: CGFloat
    let unit: CGFloat
    let renderDate: Date?
    /// Light show: stay invisible until the pad is touched.
    let onlyWhenActive: Bool

    static let tapDuration: TimeInterval = 0.45

    var body: some View {
        let state = trackball.state
        if let renderDate {
            pad(state, at: renderDate)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: state.mode == .idle)) { context in
                pad(state, at: context.date)
            }
        }
    }

    private func pad(_ s: TrackballState, at now: Date) -> some View {
        let age = now.timeIntervalSince(s.lastActivity)
        let activity: Double = s.mode == .idle ? 0 : max(0, 1 - age / 1.0)
        let scrolling = s.scrollArmed || (s.mode == .scrolling && activity > 0)
        let tapAge = now.timeIntervalSince(s.lastTap)
        let tapProgress: Double? = tapAge >= 0 && tapAge < Self.tapDuration ? tapAge / Self.tapDuration : nil
        let accent: Color = scrolling ? Color(red: 0.35, green: 0.85, blue: 1) : Color(red: 1, green: 0.62, blue: 0.25)
        let glow: Double = max(scrolling ? max(activity, 0.55) : activity, tapProgress.map { 1 - $0 } ?? 0)
        let side: CGFloat = radius * 1.84
        let half: CGFloat = side / 2
        let fingers: [CGFloat] = scrolling ? [-0.26, 0.26] : [0]
        let label = scrolling ? "SCROLL" : (tapProgress != nil ? "TAP" : "TRACKPAD")

        return ZStack {
            RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.24), Color(white: 0.08)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .opacity(0.9)
            RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
                .strokeBorder(accent.opacity(0.25 + 0.7 * glow), lineWidth: 1.5)

            if activity > 0.02 && s.trail.count > 1 {
                // Each segment fades out towards the oldest point.
                let count = s.trail.count
                ForEach(fingers, id: \.self) { offset in
                    ForEach(1..<count, id: \.self) { i in
                        trailSegment(from: s.trail[i - 1], to: s.trail[i], shift: offset * half, half: half,
                                     color: accent.opacity(0.75 * activity * Double(i) / Double(count - 1)))
                    }
                }
            }
            if activity > 0.02 {
                ForEach(fingers, id: \.self) { offset in
                    fingerDot(at: s.touch, shift: offset * half, half: half, activity: activity, accent: accent)
                }
            }
            if let p = tapProgress {
                let taps: [CGFloat] = s.tap == .secondary ? [-0.26, 0.26] : [0]
                ForEach(taps, id: \.self) { offset in
                    tapRing(at: s.touch, shift: offset * half, half: half, progress: p, accent: accent)
                }
            }

            Text(label)
                .font(.system(size: unit * 0.15, weight: .heavy, design: .rounded))
                .tracking(0.8)
                .foregroundColor(accent.opacity(0.45 + 0.5 * glow))
                .fixedSize()
                .offset(y: half + unit * 0.14)
        }
        .frame(width: side, height: side)
        .shadow(color: accent.opacity(0.85 * glow), radius: unit * 0.35 * glow)
        .opacity(onlyWhenActive ? glow : 1)
    }

    // The pieces below are separate functions with typed values on purpose: written inline in
    // `pad`, they are more than the type checker of older Swift toolchains (the CI's) gets through.

    private func trailSegment(from a: CGPoint, to b: CGPoint, shift: CGFloat, half: CGFloat, color: Color) -> some View {
        let start: CGPoint = point(a, half: half, offset: shift)
        let end: CGPoint = point(b, half: half, offset: shift)
        let style = StrokeStyle(lineWidth: radius * 0.16, lineCap: .round)
        return Path { path in
            path.move(to: start)
            path.addLine(to: end)
        }
        .stroke(color, style: style)
    }

    private func fingerDot(at touch: CGPoint, shift: CGFloat, half: CGFloat, activity: Double, accent: Color) -> some View {
        let size: CGFloat = radius * 0.3
        let fill: Color = Color.white.opacity(0.35 + 0.55 * activity)
        let glow: Color = accent.opacity(activity)
        let x: CGFloat = touch.x * half + shift
        let y: CGFloat = touch.y * half
        return Circle()
            .fill(fill)
            .frame(width: size, height: size)
            .shadow(color: glow, radius: radius * 0.15)
            .offset(x: x, y: y)
    }

    private func tapRing(at touch: CGPoint, shift: CGFloat, half: CGFloat, progress: Double, accent: Color) -> some View {
        let size: CGFloat = radius * CGFloat(0.3 + 0.9 * progress)
        let width: CGFloat = max(1, radius * 0.08 * CGFloat(1 - progress))
        let color: Color = accent.opacity(1 - progress)
        let x: CGFloat = touch.x * half + shift
        let y: CGFloat = touch.y * half
        return Circle()
            .strokeBorder(color, lineWidth: width)
            .frame(width: size, height: size)
            .offset(x: x, y: y)
    }

    private func point(_ p: CGPoint, half: CGFloat, offset: CGFloat = 0) -> CGPoint {
        CGPoint(x: half + p.x * half + offset, y: half + p.y * half)
    }
}
