import ComponentKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

extension StarterPack {
    func matchingCard(_ query: String) -> WordPackDocument.Card? {
        self.document.cards.first {
            $0.word.localizedStandardContains(query) || $0.translation.localizedStandardContains(query)
        }
    }

    func matches(_ query: String) -> Bool {
        self.document.title.localizedStandardContains(query) ||
            self.topic.title.localizedStandardContains(query) ||
            self.level.title.localizedStandardContains(query) ||
            self.matchingCard(query) != nil
    }
}

struct PackSearch<Content: View>: View {
    let query: String
    let discovery: PackDiscovery
    let saved: [PacksRequest.Row]
    @ViewBuilder let content: ([PacksRequest.Row], [StarterPack]) -> Content

    @FetchAll(Word.where { $0.packID.isNot(nil) && !$0.isArchived }) private var words: [Word]

    var body: some View {
        let ids = Set(self.words.compactMap { word in
            word.term.localizedStandardContains(self.query) || word.translation.localizedStandardContains(self.query)
                ? word.packID
                : nil
        })
        let rows = self.saved.filter { row in
            row.pack.title.localizedStandardContains(self.query) || ids.contains(row.pack.id)
        }
        let matches = (self.discovery.featured + self.discovery.remaining).filter { $0.matches(self.query) }
        if rows.isEmpty, matches.isEmpty {
            PlaceholderView(.empty, title: WordsKitStrings.Packs.noResults(self.query))
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
        } else {
            self.content(rows, matches)
        }
    }
}
