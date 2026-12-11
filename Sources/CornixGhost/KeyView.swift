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

    /// Explicit lines are kept; a single token never wraps, so it scales down instead.
    static func lineLimit(for legend: String) -> Int {
        min(max(legend.split(separator: "\n", omittingEmptySubsequences: false).count, 1), 3)
    }

    @ViewBuilder private var face: some View {
        switch resolved.face {
        case .icon(let icon):
            if icon == .bluetooth {
                bluetoothFace
            } else if let symbol = KeyIconSymbol.name(for: icon) {
                Image(systemName: symbol)
                    .font(.system(size: unit * 0.28, weight: .medium))
                    .foregroundColor(.white)
            }
        case .text(let text):
            Text(text)
                .font(.system(size: unit * (resolved.isFallback ? 0.17 : 0.26), weight: .medium, design: .rounded))
                .foregroundColor(resolved.isFallback ? .white.opacity(0.55) : .white)
                .multilineTextAlignment(.center)
                .lineLimit(Self.lineLimit(for: text))
                .minimumScaleFactor(0.5)
        }
    }

    /// Proportions of the Bluetooth face, chosen so the rune stays readable at scale 0.6 (cap about 20 px).
    private enum Glyph {
        static let sideRatio: CGFloat = 0.34      // glyph height per key unit
        static let minSide: CGFloat = 11          // floor in points; the rune turns blobby below this
        static let widthRatio: CGFloat = 0.7      // glyph width per height
        static let strokeRatio: CGFloat = 0.1
        static let minStroke: CGFloat = 1.1
        static let padRatio: CGFloat = 0.12
        static let dotRatio: CGFloat = 0.55       // dot diameter per glyph height
        static let dotRingRatio: CGFloat = 0.12
        static let minDotRing: CGFloat = 0.6
        static let dotOffsetX: CGFloat = 0.85     // in dot diameters: dot sits in the cap corner, off the rune
        static let dotOffsetY: CGFloat = -0.2
    }

    /// The drawn Bluetooth rune with the profile dot at its top-right; the dot colour is fixed, not a layer colour.
    private var bluetoothFace: some View {
        let side = max(unit * Glyph.sideRatio, Glyph.minSide)
        let dot = side * Glyph.dotRatio
        return BluetoothGlyph()
            .stroke(.white, style: StrokeStyle(lineWidth: max(side * Glyph.strokeRatio, Glyph.minStroke),
                                               lineCap: .round, lineJoin: .round))
            .frame(width: side * Glyph.widthRatio, height: side)
            .padding(side * Glyph.padRatio)
            .overlay(alignment: .topTrailing) {
                if let badge = resolved.badge {
                    Circle()
                        .fill(Self.color(for: badge))
                        .overlay(Circle().strokeBorder(Color(white: 0.09),
                                                       lineWidth: max(dot * Glyph.dotRingRatio, Glyph.minDotRing)))
                        .frame(width: dot, height: dot)
                        .offset(x: dot * Glyph.dotOffsetX, y: dot * Glyph.dotOffsetY)
                }
            }
    }

    static func color(for dot: ProfileDot) -> Color {
        switch dot {
        case .green: return Color(red: 0.25, green: 0.85, blue: 0.4)
        case .red: return Color(red: 0.95, green: 0.3, blue: 0.3)
        case .blue: return Color(red: 0.3, green: 0.6, blue: 1.0)
        }
    }

    var body: some View {
        let layer = resolved.dimmed ? nil : (resolved.tintLayer ?? resolved.ownLayer)
        let tint = layer.map(LayerPalette.color(for:))
        let radius = unit * 0.12
        let inset = unit * 0.04
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color(white: 0.09).opacity(resolved.dimmed ? 0.7 : 0.9))
            if let tint {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(tint.opacity(0.28))
            }
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(tint?.opacity(0.85) ?? .white.opacity(resolved.dimmed ? 0.08 : 0.18), lineWidth: 1)
            VStack(spacing: 0) {
                face
                if let caption = resolved.caption {
                    Text(caption)
                        .font(.system(size: unit * 0.15, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .minimumScaleFactor(0.5)
                }
            }
            .opacity(resolved.dimmed ? 0.4 : 1)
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

    var body: some View {
        let origin = CGPoint(x: bounds.minX, y: bounds.minY)
        ZStack(alignment: .topLeading) {
            ForEach(keys.indices, id: \.self) { i in
                KeyView(key: keys[i], resolved: resolved[i], unit: unit, origin: origin)
                    .equatable()
            }
            // Above every cap, so a lit key's glow is never hidden under a later neighbour.
            ForEach(pressStates.indices, id: \.self) { i in
                if keys.indices.contains(i), resolved.indices.contains(i) {
                    KeyGlowView(state: pressStates[i], model: model, key: keys[i], tintLayer: resolved[i].tintLayer,
                                style: glow, unit: unit, origin: origin)
                }
            }
        }
        .frame(width: bounds.width * unit, height: bounds.height * unit, alignment: .topLeading)
    }
}
