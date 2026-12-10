import ComponentKit
import FactoryKit
import LearningKit
import SpeechKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Every word of the selected language, filtered by stage. Tap a word to hear it; turn the phone face down and up to reveal translations.
/// Reloads the request when the language or the stage filter changes.
private struct WordsTaskID: Hashable {
    let language: Locale.Language?
    let stage: Stage?
}

public struct WordsView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordsRequest.Value()

    @State private var stage: Stage?

    @State private var languages = [Locale.Language]()

    @State private var isTranslationHidden = true

    /// Words whose translation a tap revealed while the rest stay hidden.
    @State private var revealedIDs = Set<Word.ID>()

    @State private var error: any Error?

    /// Height of the stage filters, so the empty state centres in what's left under them.
    @State private var filtersHeight: CGFloat = 0

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.pronouncer) private var pronouncer

    private let onOpenSettings: () -> Void

    public init(onOpenSettings: @escaping () -> Void) {
        self.onOpenSettings = onOpenSettings
    }

    private var hasFilters: Bool {
        self.response.counts.values.contains { $0 > 0 }
    }

    public var body: some View {
        NavigationStack {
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
                        ArchivedWordsView(language: language)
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
                    WordRow(
                        word: word,
                        isTranslationHidden: self.isTranslationHidden && !self.revealedIDs.contains(word.id),
                    ) {
                        Haptics.selection()
                        if self.revealedIDs.remove(word.id) == nil {
                            self.revealedIDs.insert(word.id)
                        }
                    }
                    .contextMenu {
                        Button(WordsKitStrings.Words.pronounce, systemImage: "speaker.wave.2") {
                            self.pronouncer.speak(word.term, language: word.sourceLanguage)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            self.perform { try self.vocabulary.delete([word.id]) }
                        } label: {
                            Label(WordsKitStrings.Words.delete, systemImage: "trash")
                        }

                        Button {
                            self.perform { try self.vocabulary.setArchived(true, ids: [word.id]) }
                        } label: {
                            Label(WordsKitStrings.Words.archive, systemImage: "archivebox")
                        }
                        .tint(.indigo)
                    }
                    .plainRow()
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
                ToolbarItem(placement: .topBarTrailing) {
                    Button(WordsKitStrings.Words.settings, systemImage: "gear", action: self.onOpenSettings)
                }
            }
            .task(id: WordsTaskID(language: self.settings?.selectedLanguage, stage: self.stage)) {
                await self.load()
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .onFaceDownAndUp {
                withAnimation {
                    self.isTranslationHidden.toggle()
                    self.revealedIDs = []
                }
                Haptics.warning()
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
            try await self.$response.load(WordsRequest(language: language, stage: self.stage), animation: .default)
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

extension View {

    /// A row of the plain list: page margins, no system separator, a dashed hairline underneath.
    fileprivate func plainRow(hasDivider: Bool = true) -> some View {
        self
            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
            .listRowSeparator(.hidden)
            .overlay(alignment: .bottom) {
                if hasDivider {
                    DashedDivider()
                }
            }
    }

}
