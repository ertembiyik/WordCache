import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

/// Words taken out of practice. Restoring one starts it over as new.
struct ArchivedWordsView: View {

    @FetchAll private var words: [Word]

    @State private var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    init(language: Locale.Language, source: WordSource) {
        self
            ._words = FetchAll(source.words(in: language).where { $0.isArchived }
                .order { $0.updatedAt.desc() })
    }

    var body: some View {
        List {
            ForEach(self.words) { word in
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.term)
                        .font(.system(.body, design: .rounded, weight: .semibold))
                    Text(word.translation)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .swipeActions(allowsFullSwipe: false) {
                    self.deleteButton(word)
                    self.restoreButton(word)
                        .tint(.blue)
                }
                #if os(macOS)
                .contextMenu {
                    self.restoreButton(word)
                    self.deleteButton(word)
                }
                #endif
            }
        }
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
        .errorAlert(self.$error)
    }

    private func deleteButton(_ word: Word) -> some View {
        Button(role: .destructive) {
            self.perform { try self.vocabulary.delete([word.id]) }
        } label: {
            Label(WordsKitStrings.Words.delete, systemImage: "trash")
        }
    }

    private func restoreButton(_ word: Word) -> some View {
        Button {
            self.perform { try self.vocabulary.setArchived(false, ids: [word.id]) }
        } label: {
            Label(WordsKitStrings.Words.restore, systemImage: "arrow.uturn.backward")
        }
    }

    private func perform(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            self.error = error
        }
    }

}
