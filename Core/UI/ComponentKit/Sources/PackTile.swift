public import SwiftUI

public struct PackTile: View {
    private let starterKey: String?
    private let title: String
    private let count: Int
    private let selected: Bool
    private let mastered: Int?
    private let byline: String?

    public init(starterKey: String?,
                title: String,
                count: Int,
                selected: Bool = false,
                mastered: Int? = nil,
                byline: String? = nil) {
        self.starterKey = starterKey
        self.title = title
        self.count = count
        self.selected = selected
        self.mastered = mastered
        self.byline = byline
    }

    public var body: some View {
        VStack(spacing: 3) {
            PackCover(starterKey: self.starterKey, title: self.title)
                .frame(maxWidth: 124)
                .padding(.bottom, 9)
                .overlay(alignment: .topTrailing) {
                    if self.selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2).symbolRenderingMode(.palette).foregroundStyle(.background, .primary)
                    }
                }
            Text(self.title).font(.system(.headline, design: .rounded))
            if let byline = self.byline {
                Text(byline).font(.caption).foregroundStyle(.secondary)
            }
            let words = ComponentKitStrings.Pack.words(self.count)
            if let mastered = self.mastered {
                Text(verbatim: "\(words) · \(ComponentKitStrings.Pack.mastered(mastered))")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text(words).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(.primary.opacity(self.selected ? 0.055 : 0), in: .rect(cornerRadius: 20))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(self.selected ? .isSelected : [])
    }
}
