import FactoryKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

/// The words tab: the selected language's words under the stage filter. A tap on a word shows its translation.
struct WatchWordsView: View {

    let languages: [Locale.Language]

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WatchWordsRequest.Value()

    @State private var stage: Stage?

    @State private var revealedIDs = Set<Word.ID>()

    @State private var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    var body: some View {
        NavigationStack {
            List {
                if self.languages.count > 1 {
                    Picker(WatchLearnKitStrings.Language.title, selection: self.languageBinding) {
                        ForEach(self.sortedLanguages) { language in
                            Text(language.titleWithFlag)
                                .tag(language)
                        }
                    }
                }

                WatchStageFilter(counts: self.response.counts, selection: self.$stage)

                ForEach(self.response.words) { word in
                    WatchWordRow(word: word, isTranslationHidden: !self.revealedIDs.contains(word.id)) {
                        if self.revealedIDs.remove(word.id) == nil {
                            self.revealedIDs.insert(word.id)
                        }
                    }
                }
            }
        }
        .task(id: WordsTrigger(language: self.settings?.selectedLanguage, stage: self.stage)) {
            await self.load()
        }
        .alert(
            WatchLearnKitStrings.Common.error,
            isPresented: Binding { self.error != nil } set: { _ in self.error = nil },
        ) {
            Button(WatchLearnKitStrings.Common.ok) { }
        } message: {
            Text(self.error?.localizedDescription ?? "")
        }
    }

    private var sortedLanguages: [Locale.Language] {
        self.languages.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    private var languageBinding: Binding<Locale.Language> {
        Binding {
            self.settings?.selectedLanguage ?? Locale.Language(identifier: "en")
        } set: { language in
            do {
                try self.vocabulary.updateSettings { $0.selectedLanguage = language }
            } catch {
                self.error = error
            }
        }
    }

    /// Follows the language that has words, then reads its list; a newer request replaces this one without an error.
    private func load() async {
        do {
            try await self.vocabulary.selectLanguageWithWords()
            let language = try await self.vocabulary.settings().selectedLanguage
            try await self.$response.load(WatchWordsRequest(language: language, stage: self.stage), animation: .default)
        } catch is CancellationError {
            return
        } catch {
            self.error = error
        }
    }

}

/// The list is read again when the language or the filter changes.
private struct WordsTrigger: Hashable {
    let language: Locale.Language?
    let stage: Stage?
}
