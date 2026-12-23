import FactoryKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

/// The words page: the selected language's words under the stage filter, with the language to pick in the trailing corner when
/// there are several. A tap on a word shows its translation.
struct WatchWordsView: View {

    let languages: [Locale.Language]

    let response: WatchWordsRequest.Value

    @Binding var stage: Stage?

    @Binding var error: any Error?

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var revealedIDs = Set<Word.ID>()

    @State private var isPickingLanguage = false

    @Injected(\Container.vocabulary) private var vocabulary

    var body: some View {
        List {
            WatchStageFilter(counts: self.response.counts, selection: self.$stage)

            ForEach(self.response.words) { word in
                WatchWordRow(word: word, isTranslationHidden: !self.revealedIDs.contains(word.id)) {
                    if self.revealedIDs.remove(word.id) == nil {
                        self.revealedIDs.insert(word.id)
                    }
                }
                .swipeActions(allowsFullSwipe: true) {
                    Button {
                        do {
                            try self.vocabulary.setArchived(true, ids: [word.id])
                        } catch {
                            self.error = error
                        }
                    } label: {
                        Label(WatchLearnKitStrings.Words.archive, systemImage: "archivebox")
                    }
                    .tint(.indigo)
                }
            }
        }
        .toolbar {
            WatchPageTitle(title: WatchLearnKitStrings.Words.title)
            if self.languages.count > 1 {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        self.isPickingLanguage = true
                    } label: {
                        Text(self.languageBinding.wrappedValue.flag)
                    }
                    .accessibilityLabel(WatchLearnKitStrings.Language.title)
                    .accessibilityValue(self.languageBinding.wrappedValue.displayName)
                }
            }
        }
        .sheet(isPresented: self.$isPickingLanguage) {
            NavigationStack {
                List(self.sortedLanguages) { language in
                    Button {
                        self.languageBinding.wrappedValue = language
                        self.isPickingLanguage = false
                    } label: {
                        HStack {
                            Text(language.titleWithFlag)
                            Spacer()
                            if language == self.languageBinding.wrappedValue {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
                .navigationTitle(WatchLearnKitStrings.Language.title)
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
