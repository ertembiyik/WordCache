#if os(macOS)
import ComponentKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Reloads the request when the language or the filter changes.
private struct WordsBrowserTaskID: Hashable {
    let source: WordSource
    let language: Locale.Language?
    let filter: WordsFilter
}

public struct WordsBrowser: View {

    @AppStorage("words.source") private var source = WordSource.all
    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordsRequest.Value()

    @State private var isTranslationHidden = true

    @State private var isSelecting = false

    @State private var error: any Error?

    private let filter: WordsFilter

    public init(filter: WordsFilter) {
        self.filter = filter
    }

    public var body: some View {
        Group {
            if self.filter == .archived {
                if let language = self.settings?.selectedLanguage {
                    ArchivedWordsView(language: language, source: self.source, isSelecting: self.$isSelecting)
                        .id(self.source)
                }
            } else {
                self.list
            }
        }
        .onChange(of: self.filter) { self.isSelecting = false }
        .toolbar {
            if !self.isSelecting {
                ToolbarItem { WordSourceMenu(source: self.$source, language: self.settings?.selectedLanguage) }
            }
        }
    }

    private var list: some View {
        WordList(
            words: self.response.words,
            packs: self.response.packs,
            isTranslationHidden: self.isTranslationHidden,
            isSelecting: self.$isSelecting,
        ) { }
            .listStyle(.plain)
            .overlay {
                if self.response.words.isEmpty, !self.$response.isLoading {
                    EmptyWordsView(stage: self.response.stage)
                        .id(self.response.stage)
                }
            }
            .toolbar {
                if !self.isSelecting {
                    ToolbarItem {
                        Toggle(isOn: self.areTranslationsShown) {
                            Label(WordsKitStrings.Words.showTranslations, systemImage: "eye")
                        }
                        .help(WordsKitStrings.Words.showTranslations)
                    }
                }
            }
            .task(id: WordsBrowserTaskID(source: self.source, language: self.settings?.selectedLanguage, filter: self.filter)) {
                await self.load()
            }
            .errorAlert(self.$error)
    }

    private var areTranslationsShown: Binding<Bool> {
        Binding {
            !self.isTranslationHidden
        } set: { isShown in
            withAnimation {
                self.isTranslationHidden = !isShown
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
