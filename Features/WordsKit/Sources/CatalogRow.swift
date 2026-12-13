import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct CatalogRow: View {
    let pack: StarterPack

    var body: some View {
        HStack(spacing: 14) {
            PackCover(starterKey: self.pack.id, title: self.pack.document.title).thumbnail
            VStack(alignment: .leading, spacing: 3) {
                Text(self.pack.document.title).font(.system(.headline, design: .rounded))
                if self.pack.level == .starter {
                    Text(self.pack.document.cards.prefix(3).map(\.word).joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                } else if let card = self.pack.document.cards.first {
                    Text(card.word).font(.subheadline).foregroundStyle(.secondary)
                    Text(card.translation).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }.fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading).contentShape(.rect)
    }
}
