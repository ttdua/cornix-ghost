import SwiftUI

struct CardIcon: View {
    var size: CGFloat
    var body: some View {
        AppIconView()
            .scaleEffect(size / 1024)
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel("\(AppInfo.name) icon")
    }
}

struct WelcomeView: View {
    let done: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            CardIcon(size: 64)
            Text(CardText.welcomeTitle).font(.title2.weight(.semibold))
            VStack(alignment: .leading, spacing: 14) {
                ForEach(CardText.welcomeBlocks, id: \.title) { block in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: block.symbol)
                            .font(.title3).frame(width: 28)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(block.title).font(.headline)
                            Text(block.body).font(.callout).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Button(CardText.getStarted, action: done)
                .keyboardShortcut(.defaultAction)
                .controlSize(.large)
                .accessibilityLabel("Get started and close the welcome")
        }
        .padding(28)
        .frame(width: 440)
        .accessibilityLabel(CardText.welcomeTitle)
    }
}
