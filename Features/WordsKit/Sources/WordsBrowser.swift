#if os(macOS)
import ComponentKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Reloads the request when the language or the sidebar's filter changes.
private struct WordsBrowserTaskID: Hashable {
    let source: WordSource
    let language: Locale.Language?
    let filter: WordsFilter
}

/// The words the Mac sidebar selected, as the window's content. A click reveals a word's translation, the toolbar's eye
/// reveals them all, and the context menu pronounces, archives and deletes.
public struct WordsBrowser: View {

    @AppStorage("words.source") private var source = WordSource.all
    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordsRequest.Value()

    @State private var isTranslationHidden = true

    /// Words whose translation a click revealed while the rest stay hidden.
    @State private var revealedIDs = Set<Word.ID>()

    @State private var newPackWord: Word?
    @State private var error: any Error?

    private let filter: WordsFilter

    public init(filter: WordsFilter) {
        self.filter = filter
    }

    public var body: some View {
        Group {
            if self.filter == .archived {
                if let language = self.settings?.selectedLanguage {
                    ArchivedWordsView(language: language, source: self.source)
                        .id(self.source)
                }
            } else {
                self.list
            }
        }
        .navigationTitle(self.filter.title)
        .toolbar { ToolbarItem { WordSourceMenu(source: self.$source, language: self.settings?.selectedLanguage) } }
    }

    private var list: some View {
        List {
            ForEach(self.response.words) { word in
                WordListRow(
                    word: word,
                    packs: self.response.packs,
                    newPackWord: self.$newPackWord,
                    isTranslationHidden: self.isTranslationHidden && !self.revealedIDs.contains(word.id),
                    onToggleReveal: {
                        if self.revealedIDs.remove(word.id) == nil {
                            self.revealedIDs.insert(word.id)
                        }
                    },
                    error: self.$error,
                )
            }
        }
        .listStyle(.plain)
        .overlay {
            if self.response.words.isEmpty, !self.$response.isLoading {
                EmptyWordsView(stage: self.response.stage)
                    .id(self.response.stage)
            }
        }
        .toolbar {
            ToolbarItem {
                Toggle(isOn: self.areTranslationsShown) {
                    Label(WordsKitStrings.Words.showTranslations, systemImage: "eye")
                }
                .help(WordsKitStrings.Words.showTranslations)
            }
        }
        .task(id: WordsBrowserTaskID(source: self.source, language: self.settings?.selectedLanguage, filter: self.filter)) {
            await self.load()
        }
        .sheet(item: self.$newPackWord) { word in
            PackEditor(learn: word.sourceLanguage.id, speak: word.targetLanguage.id, seed: word) { _ in }
        }
        .errorAlert(self.$error)
    }

    private var areTranslationsShown: Binding<Bool> {
        Binding {
            !self.isTranslationHidden
        } set: { isShown in
            withAnimation {
                self.isTranslationHidden = !isShown
                self.revealedIDs = []
            }
        }
    }

    private func load() async {
        guard let language = self.settings?.selectedLanguage else {
            return
        }

        do {
            try await self.$response.load(
                WordsRequest(language: language, source: self.source, stage: self.filter.stage),
                animation: .default,
            )
        } catch {
            self.error = error
        }
    }

}
#endif
