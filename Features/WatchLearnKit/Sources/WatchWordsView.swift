import FactoryKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

/// The words tab: the selected language's words under the stage filter. A tap on a word shows its translation.
struct WatchWordsView: View {

    let languages: [Locale.Language]

    let response: WatchWordsRequest.Value

    @Binding var stage: Stage?

    @Binding var error: any Error?

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var revealedIDs = Set<Word.ID>()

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

}
