import SwiftUI

struct AboutView: View {
    let showWelcome: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            CardIcon(size: 80)
            Text(CardText.aboutName).font(.title2.weight(.semibold))
            Text(CardText.aboutVersion).font(.callout).foregroundStyle(.secondary)
            Link(CardText.projectLinkTitle, destination: AppInfo.projectURL)
                .accessibilityLabel(CardText.projectLinkLabel)
            VStack(spacing: 2) {
                ForEach(CardText.aboutNotices, id: \.self) { Text($0) }
            }
            .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button(CardText.welcomeButton, action: showWelcome)
                    .accessibilityLabel(CardText.welcomeButtonLabel)
                Button(CardText.closeButton, action: close)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityLabel(CardText.closeButtonLabel)
            }
            .padding(.top, 4)
        }
        .padding(28)
        .frame(width: 400)
        .accessibilityLabel(CardText.aboutLabel)
    }
}
