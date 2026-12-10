import SwiftUI

/// One way to send a card: a symbol over its name.
struct ShareActionButton: View {

    let title: String

    let systemImage: String

    /// The colours of the app the action opens, top to bottom; nil for the plain look.
    var colors: [Color]?

    let action: () -> Void

    var body: some View {
        Button(action: self.action) {
            VStack(spacing: 8) {
                Image(systemName: self.systemImage)
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 52, height: 52)
                    .foregroundStyle(self.colors == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
                    .background {
                        if let colors = self.colors {
                            Circle().fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                        } else {
                            Circle().fill(.primary.opacity(0.08))
                        }
                    }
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
