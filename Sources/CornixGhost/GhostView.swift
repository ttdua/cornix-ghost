import SwiftUI

struct GhostMetrics {
    let unit: CGFloat
    let geometry: KeyboardGeometry

    init(scale: Double, geometry: KeyboardGeometry) {
        unit = (34 * CGFloat(scale)).rounded()
        self.geometry = geometry
    }

    /// Gap between neighbouring key caps.
    var keyGap: CGFloat { unit * 0.1 }
    var padding: CGFloat { max(6, (unit * 0.3).rounded()) }
    var boardSize: CGSize {
        CGSize(width: geometry.width * unit, height: geometry.height * unit)
    }
    var contentSize: CGSize {
        CGSize(width: boardSize.width + padding * 2, height: boardSize.height + padding * 2)
    }

    func rect(_ key: KeyGeometry) -> CGRect {
        let f = geometry.frame(key)
        return CGRect(x: f.minX * unit + keyGap / 2, y: f.minY * unit + keyGap / 2,
                      width: f.width * unit - keyGap, height: f.height * unit - keyGap)
    }

    func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * unit, y: p.y * unit) }
}

struct GhostView: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings

    /// The HUD replaces the keyboard, except while peeking: holding the hotkey shows the whole layout.
    static func showsHUD(model: GhostModel, settings: Settings) -> Bool {
        settings.displayMode == .hud && !model.isPeeking
    }

    /// The window size for what is shown right now.
    static func contentSize(model: GhostModel, settings: Settings) -> CGSize {
        if showsHUD(model: model, settings: settings) {
            return HUDMetrics(scale: settings.scale).contentSize
        }
        return GhostMetrics(scale: settings.scale, geometry: model.geometry).contentSize
    }

    private var effectiveOpacity: Double {
        if model.isEditing { return max(settings.opacity, 0.9) }
        if model.isPeeking { return max(settings.opacity, 0.9) }
        switch settings.displayMode {
        case .full, .hud:
            let dimmed = settings.dimWhenIdle && !model.isActive && model.currentLayer == 0
            return settings.opacity * (dimmed ? 0.3 : 1)
        case .layersOnly:
            return model.currentLayer == 0 ? 0 : settings.opacity
        case .lightShow, .lightShowLayers:
            return settings.opacity
        }
    }

    /// How strongly the layer shows through under the light show, when off the base layer.
    static let layerGhostOpacity = 0.55

    private var showsTrackball: Bool {
        settings.showTrackball && !model.geometry.isBadgeOnly
            && (model.layoutUsesTrackball || model.trackball.state.seen
                || model.trackpadAttached || settings.navigatorModule == .trackpad)
    }

    /// The layer badge moves up when the Navigator widget takes the bottom of the centre gap.
    private func badgeY(gap: CGRect) -> CGFloat {
        guard showsTrackball, settings.trackballSide == .middle else { return gap.midY }
        let widgetTop = model.geometry.trackballMiddle.y - model.geometry.trackballRadius
        return (gap.minY + widgetTop) / 2
    }

    var body: some View {
        if Self.showsHUD(model: model, settings: settings) {
            HUDView(model: model, settings: settings)
                .opacity(effectiveOpacity)
                .animation(.easeInOut(duration: 0.3), value: effectiveOpacity)
        } else {
            board
        }
    }

    @ViewBuilder
    private var board: some View {
        let m = GhostMetrics(scale: settings.scale, geometry: model.geometry)
        let mode = settings.displayMode
        let showsEverything = model.isEditing || model.isPeeking
        let lightShow = !showsEverything && (mode == .lightShow || mode == .lightShowLayers)
        // Light Show + Off-Base Layers: off the base layer, the layer shows as a ghost under the lights.
        let layerGhost = lightShow && mode == .lightShowLayers && model.currentLayer != 0
        let gap = model.geometry.centerGap

        ZStack(alignment: .topLeading) {
            if !lightShow || layerGhost {
                ZStack(alignment: .topLeading) {
                    // Under the light show, presses belong to the lights, not the key caps.
                    KeyboardLayer(model: model, settings: settings, metrics: m, highlightsPressed: !layerGhost)
                    if settings.showCombos {
                        CombosLayer(model: model, metrics: m)
                    }
                    CenterBadge(model: model, unit: m.unit)
                        .frame(width: gap.width * m.unit)
                        .position(x: gap.midX * m.unit, y: badgeY(gap: gap) * m.unit)
                }
                .opacity(layerGhost ? Self.layerGhostOpacity : 1)
                .transition(.opacity)
            }
            if lightShow {
                LightShowView(model: model, settings: settings, metrics: m)
            }

            if showsTrackball {
                let anchor = model.geometry.trackballAnchor(settings.trackballSide)
                Group {
                    if settings.navigatorModule == .trackpad {
                        TrackpadView(
                            trackball: model.trackball,
                            radius: model.geometry.trackballRadius * m.unit,
                            unit: m.unit,
                            renderDate: model.renderDate,
                            onlyWhenActive: lightShow
                        )
                    } else {
                        TrackballView(
                            trackball: model.trackball,
                            radius: model.geometry.trackballRadius * m.unit,
                            unit: m.unit,
                            renderDate: model.renderDate,
                            onlyWhenActive: lightShow
                        )
                    }
                }
                .position(m.point(anchor))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: layerGhost)
        .frame(width: m.boardSize.width, height: m.boardSize.height)
        .padding(m.padding)
        .background(EditChrome(isEditing: model.isEditing, radius: m.unit * 0.4))
        .opacity(effectiveOpacity)
        .animation(.easeInOut(duration: 0.3), value: effectiveOpacity)
        .frame(width: m.contentSize.width, height: m.contentSize.height, alignment: .topLeading)
    }
}

// MARK: - Keys

struct KeyboardLayer: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings
    let metrics: GhostMetrics
    var highlightsPressed = true

    var body: some View {
        let layers = model.layers
        let layer = model.currentLayer
        ForEach(model.geometry.keys) { key in
            // A held key keeps the legend of the layer it was pressed on.
            let pressLayer = model.pressed[key.index]
            let shownLayer = pressLayer ?? layer
            let rect = metrics.rect(key)
            KeyCapView(
                legend: KeyLabels.legend(forKeyAt: key.index, layer: shownLayer, in: layers),
                glow: settings.showLEDColors ? ledColor(key.index, layer: shownLayer, layers: layers) : nil,
                isPressed: highlightsPressed && pressLayer != nil,
                unit: metrics.unit,
                showSub: settings.showHoldLabels
            )
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
        }
        .animation(.easeOut(duration: 0.12), value: layer)
    }

    private func ledColor(_ index: Int, layer: Int, layers: [OryxLayer]) -> Color? {
        Color(ledHex: layers.first { $0.position == layer }?.key(at: index)?.glowColor)
    }
}

struct KeyCapView: View {
    let legend: KeyLegend
    let glow: Color?
    let isPressed: Bool
    let unit: CGFloat
    let showSub: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: unit * 0.2, style: .continuous)

        ZStack {
            // Solid caps without an outline: the fill alone carries the LED color.
            shape.fill(Color.black.opacity(legend.isEmpty ? 0.3 : 0.78))
            if let glow, !isPressed {
                shape.fill(glow.opacity(legend.isTransparent ? 0.25 : 0.55))
            }
            if isPressed {
                shape.fill(glow ?? Color.white)
            }

            VStack(spacing: 0) {
                if !legend.main.isEmpty {
                    Text(legend.main)
                        .font(.system(size: unit * 0.34, weight: .semibold, design: .rounded))
                        .foregroundColor(mainColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                }
                if showSub, let sub = legend.sub {
                    Text(sub)
                        .font(.system(size: unit * 0.2, weight: .medium, design: .rounded))
                        .foregroundColor(subColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
            }
            .padding(.horizontal, unit * 0.05)
        }
        .shadow(color: shadowColor, radius: isPressed ? unit * 0.3 : unit * 0.1)
        .scaleEffect(isPressed ? 0.9 : 1)
        .animation(.easeOut(duration: 0.07), value: isPressed)
    }

    private var mainColor: Color {
        if isPressed { return .black }
        if legend.isTransparent { return .white.opacity(0.3) }
        return Color(hex: legend.mainColorHex) ?? .white.opacity(0.95)
    }

    private var subColor: Color {
        if isPressed { return .black.opacity(0.7) }
        if legend.isTransparent { return .white.opacity(0.22) }
        return Color(hex: legend.subColorHex) ?? .white.opacity(0.6)
    }

    private var shadowColor: Color {
        if isPressed { return (glow ?? .white).opacity(0.9) }
        return glow?.opacity(legend.isTransparent ? 0.15 : 0.5) ?? .clear
    }
}

// MARK: - Combos

struct CombosLayer: View {
    @ObservedObject var model: GhostModel
    let metrics: GhostMetrics

    var body: some View {
        let combos = model.activeCombos
        let layers = model.layers
        ZStack(alignment: .topLeading) {
            ForEach(Array(combos.enumerated()), id: \.offset) { _, combo in
                let centers = combo.keyIndices.compactMap { model.geometry.key($0) }.map { metrics.point(model.geometry.center($0)) }
                if centers.count > 1 {
                    let hub = CGPoint(x: centers.map(\.x).reduce(0, +) / CGFloat(centers.count),
                                      y: centers.map(\.y).reduce(0, +) / CGFloat(centers.count))
                    let fired = combo.keyIndices.allSatisfy { model.pressed[$0] != nil }
                    let label = combo.trigger.flatMap { KeyLabels.actionLabel($0, layers: layers) }
                    let accent = Color(hex: label?.colorHex) ?? Color(red: 1, green: 0.78, blue: 0.3)

                    Path { path in
                        for c in centers {
                            path.move(to: hub)
                            path.addLine(to: c)
                        }
                    }
                    .stroke(fired ? accent : Color.white.opacity(0.35),
                            style: StrokeStyle(lineWidth: fired ? 2 : 1, lineCap: .round, dash: fired ? [] : [3, 3]))

                    Text(label?.text ?? combo.name ?? "combo")
                        .font(.system(size: metrics.unit * 0.19, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .padding(.horizontal, metrics.unit * 0.1)
                        .padding(.vertical, metrics.unit * 0.03)
                        .foregroundColor(fired ? .black : accent)
                        .background(Capsule().fill(fired ? accent : Color.black.opacity(0.75)))
                        .overlay(Capsule().strokeBorder(accent.opacity(0.8), lineWidth: 1))
                        .shadow(color: fired ? accent : .clear, radius: metrics.unit * 0.25)
                        .position(hub)
                }
            }
        }
        .frame(width: metrics.boardSize.width, height: metrics.boardSize.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }
}

// MARK: - Layer badge (sits in the gap between the halves)

struct CenterBadge: View {
    @ObservedObject var model: GhostModel
    let unit: CGFloat

    var body: some View {
        let color = Color(hex: LayerPalette.hex(for: model.currentLayer, in: model.layers)) ?? .white

        VStack(spacing: unit * 0.1) {
            if model.isEditing {
                Text("Drag to move\nCorner or scroll to resize\nDouble-click to lock")
                    .font(.system(size: unit * 0.22, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.9))
            } else {
                Text(model.currentLayerTitle)
                    .font(.system(size: unit * 0.36, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                HStack(spacing: unit * 0.1) {
                    Circle()
                        .fill(model.statusColor)
                        .frame(width: unit * 0.15, height: unit * 0.15)
                    Text("LAYER \(model.currentLayer)")
                        .font(.system(size: unit * 0.18, weight: .semibold, design: .rounded))
                        .tracking(1)
                        .foregroundColor(color.opacity(0.75))
                }
                if let status = model.statusNote {
                    Text(status)
                        .font(.system(size: unit * 0.18, weight: .medium, design: .rounded))
                        .foregroundColor(.orange.opacity(0.95))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.6)
                }
            }
        }
        .padding(.vertical, unit * 0.18)
        .padding(.horizontal, unit * 0.1)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: unit * 0.25, style: .continuous)
                .fill(Color.black.opacity(0.5))
                .overlay(
                    RoundedRectangle(cornerRadius: unit * 0.25, style: .continuous)
                        .strokeBorder(color.opacity(0.45), lineWidth: 1)
                )
        )
    }
}

extension GhostModel {
    var statusColor: Color {
        switch connection {
        case .connected: return .green
        case .busy, .paused: return .orange
        case .searching: return .gray
        case .failed: return .red
        }
    }

    /// A short note when something is off; nil when all is well.
    var statusNote: String? {
        switch connection {
        case .connected: return layout == nil ? "No layout" : nil
        case .busy: return "Keymapp has the keyboard"
        case .paused: return keymapp == .handedBack ? "Keymapp has it" : "Paused"
        case .searching: return "No keyboard"
        case .failed: return "HID error"
        }
    }
}

// MARK: - Edit-mode chrome

struct EditChrome: View {
    let isEditing: Bool
    let radius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape
            .fill(Color.black.opacity(isEditing ? 0.3 : 0))
            .overlay(
                shape.strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .foregroundColor(.white.opacity(isEditing ? 0.85 : 0))
            )
            .overlay(alignment: .bottomTrailing) {
                ResizeHandle(radius: radius)
                    .stroke(Color.white.opacity(isEditing ? 0.95 : 0), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: DragCatcherView.handleSize, height: DragCatcherView.handleSize)
            }
    }
}

/// The corner to drag to resize: a thick stroke around the bottom-right corner of the edit frame.
struct ResizeHandle: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(radius, rect.width / 2, rect.height / 2)
        let inset: CGFloat = 3 // half the stroke, to stay inside the window
        let right = rect.maxX - inset, bottom = rect.maxY - inset
        // The arms stop short of the grab area's far edges, so the round caps stay inside it.
        var path = Path()
        path.move(to: CGPoint(x: right, y: rect.minY + inset * 2))
        path.addLine(to: CGPoint(x: right, y: bottom - r))
        path.addArc(center: CGPoint(x: right - r, y: bottom - r), radius: r,
                    startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX + inset * 2, y: bottom))
        return path
    }
}

// MARK: - Colors

extension Color {
    init?(hex: String?) {
        guard let rgb = Color.parseHex(hex) else { return nil }
        self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
    }

    /// Like `init(hex:)` but treats black (LED off) as no color.
    init?(ledHex: String?) {
        guard let rgb = Color.parseHex(ledHex), rgb.r + rgb.g + rgb.b > 0.02 else { return nil }
        self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
    }

    static func parseHex(_ hex: String?) -> (r: Double, g: Double, b: Double)? {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        return (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }
}
