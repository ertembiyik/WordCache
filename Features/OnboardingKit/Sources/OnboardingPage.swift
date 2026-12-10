import ComponentKit
import SwiftUI

/// A step of the introduction: a large title, an optional line under it, the step's content, and whatever sits at the bottom.
/// On iPad the page keeps to the readable width, centred.
struct OnboardingPage<Content: View, Footer: View>: View {

    let title: String

    var subtitle: String?

    /// Lines kept for the subtitle, so one that changes doesn't move what's under it.
    var subtitleLines = 1

    /// Content that sizes itself and needs the whole width: a swiped card flies off the screen's edges, not the column's.
    var isContentFullWidth = false

    @ViewBuilder let content: Content

    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(self.title)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)

                if let subtitle = self.subtitle {
                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(self.subtitleLines...)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .readableWidth(alignment: .leading)

            Group {
                if self.isContentFullWidth {
                    self.content
                } else {
                    self.content
                        .readableWidth()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            self.footer
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .readableWidth()
        }
    }

}
