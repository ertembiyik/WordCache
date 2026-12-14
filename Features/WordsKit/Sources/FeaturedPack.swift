import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct FeaturedPack: View {
    let document: WordPackDocument
    let key: String

    var body: some View {
        let cover = PackCover(starterKey: self.key, title: self.document.title, icon: self.document.icon)
        VStack(alignment: .leading, spacing: 20) {
            if let card = self.document.cards.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.word).font(.system(.title, design: .rounded, weight: .bold))
                    Text(card.translation).font(.body).foregroundStyle(.secondary)
                }.frame(maxHeight: .infinity, alignment: .leading)
            }
            HStack(spacing: 12) {
                cover.thumbnail
                VStack(alignment: .leading, spacing: 3) {
                    Text(self.document.title).font(.system(.headline, design: .rounded))
                    Text(StarterPack.Level.description(key: self.key, count: self.document.cards.count))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").foregroundStyle(.secondary).accessibilityHidden(true)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(.linearGradient(
                    colors: [cover.tint.swatch.opacity(0.12), cover.tint.swatch.opacity(0.32)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing,
                ))
        }
        .contentShape(.rect(cornerRadius: 24))
    }
}
