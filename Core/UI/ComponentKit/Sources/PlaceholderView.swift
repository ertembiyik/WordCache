public import SwiftUI

/// What a screen shows in place of content it doesn't have: an illustration over a title and a line of explanation.
public struct PlaceholderView: View {

    private let image: Image

    private let title: String

    private let description: String

    @ScaledMetric(relativeTo: .title2) private var imageSide: CGFloat = 100

    public init(image: Image, title: String, description: String) {
        self.image = image
        self.title = title
        self.description = description
    }

    public var body: some View {
        VStack(spacing: 0) {
            self.image
                .resizable()
                .scaledToFit()
                .frame(width: self.imageSide, height: self.imageSide)
                .accessibilityHidden(true)

            Text(self.title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .padding(.top, 16)

            Text(self.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 305)
        .accessibilityElement(children: .combine)
    }

}
