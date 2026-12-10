import SwiftUI

/// One way to send a card: a symbol over its name.
struct ShareActionButton: View {

    let title: String

    let systemImage: String

    let action: () -> Void

    var body: some View {
        Button(action: self.action) {
            VStack(spacing: 8) {
                Image(systemName: self.systemImage)
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.12), in: .circle)
                    .contentTransition(.symbolEffect(.replace))

                Text(self.title)
                    .font(.system(.footnote, design: .rounded, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

}
