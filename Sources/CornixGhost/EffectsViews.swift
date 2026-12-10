import SwiftUI

/// The translucent panel the ghost sits on.
struct GlassPanel: View {
    let radius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape
            .fill(Color.black.opacity(0.5))
            .overlay(shape.strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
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
