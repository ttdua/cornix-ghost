import SwiftUI

/// Axis-aligned bounds of placed keys in key units, including the corners of rotated keys.
struct KeyBounds: Equatable {
    let minX: Double
    let minY: Double
    let maxX: Double
    let maxY: Double

    var width: Double { maxX - minX }
    var height: Double { maxY - minY }

    init(keys: [KLEKey]) {
        let corners = keys.flatMap(Self.corners)
        minX = corners.map(\.x).min() ?? 0
        minY = corners.map(\.y).min() ?? 0
        maxX = corners.map(\.x).max() ?? 0
        maxY = corners.map(\.y).max() ?? 0
    }

    /// The four corners after rotating about the key's origin (clockwise on screen, as in KLE).
    static func corners(of key: KLEKey) -> [(x: Double, y: Double)] {
        [(0.0, 0.0), (key.w, 0), (key.w, key.h), (0, key.h)].map { rotated(key, dx: $0, dy: $1) }
    }

    /// The centre of the key after rotating about its origin, in key units.
    static func centre(of key: KLEKey) -> (x: Double, y: Double) {
        rotated(key, dx: key.w / 2, dy: key.h / 2)
    }

    /// The point `(dx, dy)` from the key's top-left, rotated by the key's angle about its origin.
    private static func rotated(_ key: KLEKey, dx: Double, dy: Double) -> (x: Double, y: Double) {
        let radians = key.angle * .pi / 180
        let (s, c) = (sin(radians), cos(radians))
        let px = key.x + dx - key.originX
        let py = key.y + dy - key.originY
        return (key.originX + px * c - py * s, key.originY + px * s + py * c)
    }
}

/// Places a key-sized view like the cap: rotated about the key's origin, then offset from the board's top-left.
struct KeyPlacement: ViewModifier {
    let key: KLEKey
    let unit: CGFloat
    /// Top-left of the board in key units.
    let origin: CGPoint

    func body(content: Content) -> some View {
        content
            .frame(width: key.w * unit, height: key.h * unit)
            .rotationEffect(
                .degrees(key.angle),
                anchor: UnitPoint(
                    x: key.w == 0 ? 0.5 : (key.originX - key.x) / key.w,
                    y: key.h == 0 ? 0.5 : (key.originY - key.y) / key.h))
            .offset(x: (key.x - origin.x) * unit, y: (key.y - origin.y) * unit)
    }
}

/// One key: legend on a rounded cap, placed by rotating about the key's origin, then offsetting.
/// Equatable so a layer step only redraws keys whose resolved legend changed.
struct KeyView: View, Equatable {
    let key: KLEKey
    let resolved: ResolvedKey
    let unit: CGFloat
    /// Top-left of the board in key units; keys are placed relative to it.
    var origin: CGPoint = .zero

    /// Written by hand to keep equality content-based: a press or a layer step that leaves the resolved key
    /// unchanged does not redraw the cap. The press glow lives in `KeyGlowView`, above all caps.
    static func == (lhs: KeyView, rhs: KeyView) -> Bool {
        lhs.key == rhs.key && lhs.resolved == rhs.resolved && lhs.unit == rhs.unit && lhs.origin == rhs.origin
    }

    /// Opacity of the face and caption of a dimmed key (one that falls through from a lower layer).
    static let dimmedFaceOpacity = 0.5

    static func faceOpacity(for resolved: ResolvedKey) -> Double {
        resolved.dimmed ? dimmedFaceOpacity : 1
    }

    /// Text lines of a key face and its caption, each fitted to the cap; icons yield no face lines.
    struct LegendFits: Equatable {
        let face: [LegendFit.Result]
        let caption: LegendFit.Result?
    }

    /// Width a legend may use: the key width less the cap inset and padding (0.04 * 2 + 0.05 * 2).
    static func legendFits(for resolved: ResolvedKey, key: KLEKey, unit: CGFloat) -> LegendFits {
        let width = key.w * unit - 0.18 * unit
        var face: [LegendFit.Result] = []
        if case .text(let text) = resolved.face {
            let base = max(unit * (resolved.isFallback ? 0.17 : 0.26), LegendFit.floor)
            face = LegendFit.lines(text, width: width, base: base)
        }
        let caption = resolved.caption.map {
            LegendFit.fit($0, width: width, base: max(unit * 0.15, LegendFit.floor))
        }
        return LegendFits(face: face, caption: caption)
    }

    private static func legendText(_ result: LegendFit.Result) -> some View {
        Text(result.text)
            .font(.system(size: result.size, weight: .medium, design: .rounded))
            .lineLimit(1)
            .truncationMode(.tail)
    }

    @ViewBuilder private func face(_ lines: [LegendFit.Result]) -> some View {
        switch resolved.face {
        case .icon(let icon):
            if icon == .bluetooth {
                bluetoothFace
            } else if let arrow = icon.cursorArrow {
                cursorArrowFace(arrow.style, pointsLeft: arrow.pointsLeft)
            } else if let symbol = KeyIconSymbol.name(for: icon) {
                Image(systemName: symbol)
                    .font(.system(size: unit * 0.28, weight: .medium))
                    .foregroundColor(.white)
            }
        case .text:
            VStack(spacing: 0) {
                ForEach(lines.indices, id: \.self) { Self.legendText(lines[$0]) }
            }
            .foregroundColor(resolved.isFallback ? .white.opacity(0.55) : .white)
            .multilineTextAlignment(.center)
        }
    }

    /// The layer whose colour tints the key: a layer key's target, else the shown layer for an own assignment;
    /// none for a transparent key or a plain base legend.
    static func tint(for resolved: ResolvedKey) -> Int? {
        resolved.dimmed ? nil : (resolved.tintLayer ?? resolved.ownLayer)
    }

    /// The Bluetooth rune, white and centred; the profile is shown by the cap tint, not by a mark on the face.
    private var bluetoothFace: some View {
        let side = max(unit * 0.34, 11) // floor in points: the rune turns blobby below this at scale 0.6
        return BluetoothGlyph()
            .stroke(.white, style: StrokeStyle(lineWidth: max(side * 0.1, 1.1), lineCap: .round, lineJoin: .round))
            .frame(width: side * 0.7, height: side)
            .padding(side * 0.12)
    }

    /// A code-drawn arrow ending in a cursor mark, white and centred; wide enough to read at scale 0.6.
    private func cursorArrowFace(_ style: ArrowCursorGlyph.Style, pointsLeft: Bool) -> some View {
        let height = max(unit * 0.28, 9)
        let glyph = ArrowCursorGlyph(style: style, pointsLeft: pointsLeft)
        return glyph.fill(.white)
            .overlay(glyph.stroke(.white, style: StrokeStyle(lineWidth: max(height * 0.1, 1), lineCap: .round, lineJoin: .round)))
            .frame(width: height * 1.5, height: height)
            .padding(height * 0.1)
    }

    /// Cap tint: the profile colour of a Bluetooth key (on every layer), else the layer colour from `tint(for:)`.
    /// A dimmed key falls through from a lower layer and stays untinted.
    static func capTint(for resolved: ResolvedKey) -> Color? {
        if let badge = resolved.badge, !resolved.dimmed { return color(for: badge) }
        return tint(for: resolved).map(LayerPalette.color(for:))
    }

    /// Static outline of a destructive key; outside every layer and profile colour.
    static let destructiveRed = Color(red: 1.0, green: 0.12, blue: 0.10)

    /// Destructive: red at full opacity. Otherwise the cap tint at 0.85, or white at 0.08 dimmed and 0.18 undimmed.
    static func borderColor(for resolved: ResolvedKey) -> Color {
        if resolved.isDestructive { return destructiveRed }
        return capTint(for: resolved)?.opacity(0.85) ?? .white.opacity(resolved.dimmed ? 0.08 : 0.18)
    }

    static func borderWidth(for resolved: ResolvedKey) -> CGFloat {
        resolved.isDestructive ? 2 : 1
    }

    static func color(for dot: ProfileDot) -> Color {
        switch dot {
        case .green: return Color(red: 0.25, green: 0.85, blue: 0.4)
        case .red: return Color(red: 0.95, green: 0.3, blue: 0.3)
        case .blue: return Color(red: 0.3, green: 0.6, blue: 1.0)
        }
    }

    var body: some View {
        let tint = Self.capTint(for: resolved)
        let radius = unit * 0.12
        let inset = unit * 0.04
        let fits = Self.legendFits(for: resolved, key: key, unit: unit)
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color(white: 0.09).opacity(resolved.dimmed ? 0.7 : 0.9))
            if let tint {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(tint.opacity(0.28))
            }
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Self.borderColor(for: resolved), lineWidth: Self.borderWidth(for: resolved))
            VStack(spacing: 0) {
                face(fits.face)
                if let caption = fits.caption {
                    Self.legendText(caption)
                        .foregroundColor(.white.opacity(0.75))
                }
            }
            .opacity(Self.faceOpacity(for: resolved))
            .padding(unit * 0.05)
        }
        .frame(width: key.w * unit - inset * 2, height: key.h * unit - inset * 2)
        .modifier(KeyPlacement(key: key, unit: unit, origin: origin))
    }
}

/// All keys of the shown layer; each key view is skipped when its inputs are unchanged.
struct KeyBoardView: View {
    let keys: [KLEKey]
    let resolved: [ResolvedKey]
    /// One per key, in the order of `keys`; empty draws no highlights.
    let pressStates: [KeyPressState]
    let bounds: KeyBounds
    let unit: CGFloat
    let model: GhostModel
    let glow: GlowStyle
    let settings: Settings

    var body: some View {
        let origin = CGPoint(x: bounds.minX, y: bounds.minY)
        ZStack(alignment: .topLeading) {
            KeyCapLayer(keys: keys, resolved: resolved, unit: unit, origin: origin, settings: settings,
                        onBase: model.layerIndex == 0,
                        peeking: model.isPeeking, editing: model.isEditing)
            // Above every cap and outside their fade: a press draws with no cap beneath and is never hidden by a neighbour.
            ForEach(pressStates.indices, id: \.self) { i in
                if keys.indices.contains(i), resolved.indices.contains(i) {
                    KeyGlowView(state: pressStates[i], model: model, key: keys[i], resolved: resolved[i], tintLayer: resolved[i].tintLayer,
                                style: glow, unit: unit, origin: origin)
                }
            }
        }
        .frame(width: bounds.width * unit, height: bounds.height * unit, alignment: .topLeading)
    }
}

/// The caps at the opacity the display mode asks for. Level is 0 or 1; only hover and the Opacity setting scale the
/// whole overlay.
private struct KeyCapLayer: View {
    let keys: [KLEKey]
    let resolved: [ResolvedKey]
    let unit: CGFloat
    let origin: CGPoint
    @ObservedObject var settings: Settings
    let onBase: Bool
    let peeking: Bool
    let editing: Bool

    var body: some View {
        let level = DisplayPolicy.capLevel(.init(
            mode: settings.displayMode, onBase: onBase, peeking: peeking,
            editing: editing, showBaseGhost: settings.showBaseGhost))
        ZStack(alignment: .topLeading) {
            ForEach(keys.indices, id: \.self) { i in
                KeyView(key: keys[i], resolved: resolved[i], unit: unit, origin: origin)
                    .equatable()
            }
        }
        .opacity(level)
        .animation(.easeInOut(duration: DisplayPolicy.fadeDuration), value: level)
    }
}
