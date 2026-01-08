import Dependencies
import SQLiteData
import SwiftUI

struct ArchivedWordsScreenView: View {

    private let selectedLanguage: Locale.Language

    @State @FetchAll private var archivedWords: [Word] = []

    @State private var error: Error?

    @Dependency(\.defaultDatabase) private var database

    init(selectedLanguage: Locale.Language) {
        self.selectedLanguage = selectedLanguage
    }

    var body: some View {
        List {
            ForEach(self.archivedWords) { word in
                WordListCellView(word: word, isTranslationSpoilerOn: false)
                    .swipeActions(allowsFullSwipe: false) {
                        Button {
                            self.restore(word)
                        } label: {
                            Label("Restore", systemImage: "arrow.uturn.backward")
                        }
                        .tint(.blue)

                        Button(role: .destructive) {
                            self.delete(word)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
        .scrollIndicators(.hidden)
        .navigationTitle("Archived")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: self.selectedLanguage.id) {
            await self.loadArchivedWords()
        }
        .errorAlert(error: self.$error)
    }

    private func loadArchivedWords() async {
        do {
            try await self.$archivedWords.wrappedValue.load(
                Word
                    .where { $0.isLearning.eq(false) }
                    .and(
                        Word.where {
                            $0.sourceLanguage.eq(self.selectedLanguage)
                        }
                    )
                    .order { $0.updatedAt.desc() }
            )
        } catch {
            self.error = error
        }
    }

    private func restore(_ word: Word) {
        let updatedWord = Word(
            id: word.id,
            term: word.term,
            translation: word.translation,
            sourceLanguage: word.sourceLanguage,
            targetLanguage: word.targetLanguage,
            progress: 0,
            isLearning: true,
            createdAt: word.createdAt,
            updatedAt: Date().timeIntervalSince1970
        )

        do {
            try self.database.write { db in
                try Word.upsert {
                    updatedWord
                }
                .execute(db)
            }
        } catch {
            self.error = error
        }
    }

    private func delete(_ word: Word) {
        do {
            try self.database.write { db in
                try Word.where { $0.id.in([word.id]) }.delete().execute(db)
            }
        } catch {
            self.error = error
        }
    }

}
