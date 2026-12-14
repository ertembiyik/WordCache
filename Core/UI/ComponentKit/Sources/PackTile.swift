public import SwiftUI
public import WordModelKit

public struct PackTile: View {
    private let cover: PackCover
    private let title: String
    private let count: Int
    private let selected: Bool
    private let usesThumbnail: Bool
    private let mastered: Int?

    public init(starterKey: String?,
                title: String,
                count: Int,
                color: WordPack.Tint? = nil,
                icon: WordPack.Icon? = nil,
                selected: Bool = false,
                usesThumbnail: Bool = false,
                mastered: Int? = nil) {
        self.cover = PackCover(starterKey: starterKey, title: title, color: color, icon: icon)
        self.title = title
        self.count = count
        self.selected = selected
        self.usesThumbnail = usesThumbnail
        self.mastered = mastered
    }

    public var body: some View {
        VStack(alignment: self.usesThumbnail ? .leading : .center, spacing: 3) {
            Group {
                if self.usesThumbnail {
                    self.cover.thumbnail
                } else {
                    self.cover.frame(maxWidth: 124)
                }
            }.padding(.bottom, 9)
            Text(self.title).font(.system(.headline, design: .rounded)).lineLimit(2)
            Text(ComponentKitStrings.Pack.words(self.count)).font(.subheadline).foregroundStyle(.secondary)
            if let mastered = self.mastered, mastered > 0 {
                ProgressView(value: Double(mastered), total: Double(self.count))
                    .tint(self.cover.tint.swatch)
                    .frame(maxWidth: 80)
                    .accessibilityLabel(ComponentKitStrings.Pack.mastered(mastered))
                    .padding(.top, 3)
            }
        }
        .multilineTextAlignment(self.usesThumbnail ? .leading : .center)
        .padding(8)
        .frame(maxWidth: .infinity, alignment: self.usesThumbnail ? .leading : .center)
        .background(self.cover.tint.swatch.opacity(self.selected ? 0.10 : 0), in: .rect(cornerRadius: 20))
        .overlay {
            if self.selected {
                RoundedRectangle(cornerRadius: 20).strokeBorder(self.cover.tint.swatch, lineWidth: 2)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(self.selected ? .isSelected : [])
    }
}
