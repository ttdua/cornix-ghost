import SwiftUI

/// Size of the HUD window. It's fixed per scale, so the window never jumps around when the layer
/// name gets longer or shorter; the pill inside hugs the name and long names shrink to fit.
struct HUDMetrics {
    let unit: CGFloat

    init(scale: Double) {
        unit = (34 * CGFloat(scale)).rounded()
    }

    var contentSize: CGSize {
        CGSize(width: (unit * 7).rounded(), height: (unit * 2).rounded())
    }
}

/// HUD display mode: the active layer's name in a small pill, nothing else.
/// A status line only shows up when something is wrong (no keyboard, Keymapp holds it, ...).
struct HUDView: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings

    var body: some View {
        let m = HUDMetrics(scale: settings.scale)
        let unit = m.unit
        let color = Color(hex: LayerPalette.hex(for: model.currentLayer, in: model.layers)) ?? .white
        let shape = RoundedRectangle(cornerRadius: unit * 0.45, style: .continuous)
        let note = model.isEditing ? "Drag · scroll to resize · double-click to lock" : model.statusNote

        VStack(spacing: unit * 0.04) {
            Text(model.currentLayerTitle)
                .font(.system(size: unit * 0.6, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .id(model.currentLayer)
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            if let note {
                HStack(spacing: unit * 0.1) {
                    if !model.isEditing {
                        Circle()
                            .fill(model.statusColor)
                            .frame(width: unit * 0.14, height: unit * 0.14)
                    }
                    Text(note)
                        .font(.system(size: unit * 0.2, weight: .medium, design: .rounded))
                        .foregroundColor(model.isEditing ? .white.opacity(0.9) : .orange.opacity(0.95))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
        .padding(.horizontal, unit * 0.45)
        .padding(.vertical, unit * 0.16)
        .background(
            shape.fill(Color.black.opacity(0.6))
                .overlay(shape.strokeBorder(color.opacity(0.6), lineWidth: 1.5))
                .shadow(color: color.opacity(0.35), radius: unit * 0.25)
        )
        .animation(.easeOut(duration: 0.15), value: model.currentLayer)
        .padding(unit * 0.15)
        .frame(width: m.contentSize.width, height: m.contentSize.height)
        .background(EditChrome(isEditing: model.isEditing, radius: unit * 0.4))
    }
}
