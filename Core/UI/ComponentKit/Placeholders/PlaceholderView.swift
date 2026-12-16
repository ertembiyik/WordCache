public import SwiftUI

#if os(watchOS)
private typealias Artwork = WatchLearnKitAsset
#else
private typealias Artwork = ComponentKitAsset
#endif

public struct PlaceholderView: View {

    public enum Illustration {
        case add
        case empty
        case learning
        case caughtUp

        fileprivate var image: Image {
            switch self {
            case .add: Artwork.emptyAll.swiftUIImage
            case .empty: Artwork.emptyNew.swiftUIImage
            case .learning: Artwork.emptyLearning.swiftUIImage
            case .caughtUp: Artwork.emptyMastered.swiftUIImage
            }
        }
    }

    private let illustration: Illustration
    private let title: String
    private let description: String?

    #if os(watchOS)
    @ScaledMetric(relativeTo: .headline) private var imageSide: CGFloat = 48
    #else
    @ScaledMetric(relativeTo: .title2) private var imageSide: CGFloat = 100
    #endif

    public init(_ illustration: Illustration, title: String, description: String? = nil) {
        self.illustration = illustration
        self.title = title
        self.description = description
    }

    public var body: some View {
        ViewThatFits(in: .vertical) {
            self.content.fixedSize(horizontal: false, vertical: true)
            ScrollView { self.content }
        }
        .frame(maxWidth: 305)
    }

    private var content: some View {
        VStack(spacing: 0) {
            self.illustration.image
                .resizable()
                .scaledToFit()
                .frame(width: self.imageSide, height: self.imageSide)
                .accessibilityHidden(true)

            Text(self.title)
                #if os(watchOS)
                .font(.headline)
                .padding(.top, 4)
                #else
                .font(.system(.title2, design: .rounded, weight: .bold))
                .padding(.top, 16)
                #endif

            if let description = self.description {
                Text(description)
                    #if os(watchOS)
                    .font(.footnote)
                    .padding(.top, 4)
                    #else
                    .font(.body)
                    .padding(.top, 8)
                    #endif
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

}
