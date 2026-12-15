import ComponentKit
import SQLiteData
import SwiftUI
import WordModelKit

/// Words taken out of practice. Restoring one starts it over as new.
struct ArchivedWordsView: View {

    @FetchAll private var words: [Word]

    init(language: Locale.Language, source: WordSource) {
        self
            ._words = FetchAll(source.words(in: language).where { $0.isArchived }
                .order { $0.updatedAt.desc() })
    }

    var body: some View {
        WordList(words: self.words, archived: true) { }
            .overlay {
                if self.words.isEmpty, !self.$words.isLoading {
                    PlaceholderView(
                        image: Image(systemName: "archivebox"),
                        title: WordsKitStrings.Words.Empty.Archived.title,
                        description: WordsKitStrings.Words.Empty.Archived.description,
                    )
                    .padding(.horizontal, 24)
                }
            }
            .softEdges()
            .navigationTitle(WordsKitStrings.Words.archived)
            .inlineNavigationTitle()
    }
}
