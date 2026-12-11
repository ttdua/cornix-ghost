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

/// HUD display mode: the layer name in a small pill, plus the edit hint while editing.
struct HUDView: View {
    @ObservedObject var model: GhostModel
    @ObservedObject var settings: Settings
    let unlock: UnlockPromptState

    var body: some View {
        let m = HUDMetrics(scale: settings.scale)
        let unit = m.unit
        let shape = RoundedRectangle(cornerRadius: unit * 0.45, style: .continuous)

        VStack(spacing: unit * 0.04) {
            if model.isEditing {
                layerName(unit: unit)
            } else {
                UnlockHintOr(state: unlock, layout: { model.layout }, fontSize: unit * 0.4) {
                    layerName(unit: unit)
                }
            }
            if model.isEditing {
                Text("Drag · scroll to resize · double-click to lock")
                    .font(.system(size: unit * 0.2, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding(.horizontal, unit * 0.45)
        .padding(.vertical, unit * 0.16)
        .background(
            shape.fill(Color.black.opacity(0.6))
                .overlay(shape.strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
        )
        .animation(.easeOut(duration: 0.15), value: model.layerName)
        .padding(unit * 0.15)
        .frame(width: m.contentSize.width, height: m.contentSize.height)
        .background(EditChrome(isEditing: model.isEditing, radius: unit * 0.4))
        .opacity(overlayOpacity)
        .animation(.easeOut(duration: OverlayOpacity.fadeDuration), value: overlayOpacity)
    }

    private var overlayOpacity: Double {
        OverlayOpacity.value(setting: settings.opacity, hovered: model.isPointerOver,
                             editing: model.isEditing, peeking: model.isPeeking)
    }

    private func layerName(unit: CGFloat) -> some View {
        Text(model.layerName)
            .font(.system(size: unit * 0.6, weight: .bold, design: .rounded))
            .foregroundColor(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .id(model.layerName)
            .transition(.opacity.combined(with: .scale(scale: 0.92)))
    }
}
