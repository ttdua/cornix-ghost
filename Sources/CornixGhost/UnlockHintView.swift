import SwiftUI

/// Which surface text wins: edit hints beat the unlock hint, which beats the layer name.
enum UnlockHint {
    static func shows(isUnlocking: Bool, isEditing: Bool) -> Bool { isUnlocking && !isEditing }
}

/// "Hold A + S" and the countdown the keyboard reports, in the ghost's badge style.
/// Redrawn only when the keyboard reports a new value; no timer of its own.
struct UnlockHintView: View {
    @ObservedObject var state: UnlockPromptState
    /// The cached layout, read when the keys change; the hint does not observe the ghost.
    let layout: () -> VialLayout?
    let fontSize: CGFloat

    var body: some View {
        VStack(spacing: fontSize * 0.15) {
            Text(UnlockPrompt.text(keys: state.keys, layout: layout()))
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
            Text(state.remaining.map { "Keep holding… \($0)" } ?? "Keep holding")
                .font(.system(size: fontSize * 0.6, weight: .medium, design: .rounded).monospacedDigit())
                .opacity(0.9)
        }
        .foregroundColor(.white)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.4)
    }
}

/// The unlock hint while the flow runs, otherwise `fallback` (the layer name). Observes only `state`.
struct UnlockHintOr<Fallback: View>: View {
    @ObservedObject var state: UnlockPromptState
    let layout: () -> VialLayout?
    let fontSize: CGFloat
    @ViewBuilder let fallback: () -> Fallback

    var body: some View {
        if state.isUnlocking {
            UnlockHintView(state: state, layout: layout, fontSize: fontSize)
        } else {
            fallback()
        }
    }
}
