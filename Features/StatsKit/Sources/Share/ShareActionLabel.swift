import SwiftUI

/// What a share action looks like, for the ones the system provides the button for.
struct ShareActionLabel: View {

    let title: String

    let systemImage: String

    var colors: [Color]?

    var body: some View {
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

}
