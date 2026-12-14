#if os(iOS)
import ComponentKit
import FactoryKit
import LearningKit
import NavigatorUI
import SQLiteData
public import SwiftUI
import WordModelKit

/// Every word of the selected language, filtered by stage. Tap a word to hear it; turn the phone face down and up to reveal translations.
/// Reloads the request when the language or the stage filter changes.
private struct WordsTaskID: Hashable {
    let source: WordSource
    let language: Locale.Language?
    let stage: Stage?
}

public struct WordsView: View {

    @AppStorage("words.source") private var source = WordSource.all
    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordsRequest.Value()

    @State private var stage: Stage?

    @State private var languages = [Locale.Language]()

    @State private var isTranslationHidden = true

    /// Words whose translation a tap revealed while the rest stay hidden.
    @State private var revealedIDs = Set<Word.ID>()

    @State private var newPackWord: Word?
    @State private var error: any Error?

    /// Height of the stage filters, so the empty state centres in what's left under them.
    @State private var filtersHeight: CGFloat = 0

    @Injected(\Container.vocabulary) private var vocabulary

    private let onOpenSettings: () -> Void

    public init(onOpenSettings: @escaping () -> Void) {
        self.onOpenSettings = onOpenSettings
    }

    private var hasFilters: Bool {
        self.response.counts.values.contains { $0 > 0 }
    }

    public var body: some View {
        ManagedNavigationStack {
            List {
                if self.hasFilters {
                    StagePicker(counts: self.response.counts, selection: self.$stage)
                        .padding(.bottom, 8)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { height in
                            self.filtersHeight = height
                        }
                        .plainRow(hasDivider: false)
                }

                if self.response.archivedCount > 0, let language = self.settings?.selectedLanguage {
                    NavigationLink {
                        ArchivedWordsView(language: language, source: self.source)
                            .id(self.source)
                    } label: {
                        LabeledContent {
                            Text(self.response.archivedCount, format: .number)
                        } label: {
                            Label(WordsKitStrings.Words.archived, systemImage: "archivebox")
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 12)
                    }
                    .plainRow()
                }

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
            .readableContentMargins()
            .overlay {
                if self.response.words.isEmpty, !self.$response.isLoading {
                    EmptyWordsView(stage: self.response.stage)
                        .id(self.response.stage)
                        .padding(.top, self.hasFilters ? self.filtersHeight : 0)
                }
            }
            .softEdges()
            .inlineNavigationTitle()
            .toolbar {
                LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
                ToolbarItem(placement: .barTrailing) { WordSourceMenu(
                    source: self.$source,
                    language: self.settings?.selectedLanguage,
                ) }
                ToolbarItem(placement: .barTrailing) {
                    Button(WordsKitStrings.Words.settings, systemImage: "gear", action: self.onOpenSettings)
                }
            }
            .task(id: WordsTaskID(source: self.source, language: self.settings?.selectedLanguage, stage: self.stage)) {
                await self.load()
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .onChange(of: self.source) { self.stage = nil }
            .onFaceDownAndUp {
                withAnimation {
                    self.isTranslationHidden.toggle()
                    self.revealedIDs = []
                }
                Haptics.warning()
            }
            .sheet(item: self.$newPackWord) { word in
                PackEditor(learn: word.sourceLanguage.id, speak: word.targetLanguage.id, seed: word) { _ in }
            }
            .errorAlert(self.$error)
        }
    }

    private var languageBinding: Binding<Locale.Language> {
        Binding {
            self.settings?.selectedLanguage ?? Locale.Language(identifier: "en")
        } set: { language in
            self.stage = nil
            self.perform {
                try self.vocabulary.updateSettings { $0.selectedLanguage = language }
            }
        }
    }

    private func load() async {
        guard let language = self.settings?.selectedLanguage else {
            return
        }

        do {
            try await self.$response.load(
                WordsRequest(language: language, source: self.source, stage: self.stage),
                animation: .default,
            )
        } catch {
            self.error = error
        }
    }

    private func perform(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            self.error = error
            Haptics.error()
        }
    }

}
#endif
