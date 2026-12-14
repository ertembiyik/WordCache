import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct CatalogRow: View {
    let pack: StarterPack
    var showsLevel = false
    var query = ""

    var body: some View {
        HStack(spacing: 14) {
            if self.query.isEmpty {
                self.pack.cover.thumbnail
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(self.pack.document.title).font(.system(.headline, design: .rounded))
                if self.showsLevel {
                    Text(StarterPack.Level.description(key: self.pack.id, count: self.pack.document.cards.count))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if !self.query.isEmpty, let card = self.pack.matchingCard(self.query) {
                    Text(verbatim: "\(card.word) · \(card.translation)").font(.subheadline).foregroundStyle(.secondary)
                } else if self.pack.level == .starter {
                    Text(self.pack.document.cards.prefix(3).map(\.word).joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                } else if let card = self.pack.document.cards.first {
                    Text(card.word).font(.subheadline).foregroundStyle(.secondary)
                    if !self.showsLevel {
                        Text(card.translation).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
            if !self.showsLevel {
                Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }.fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading).contentShape(.rect)
    }
}
