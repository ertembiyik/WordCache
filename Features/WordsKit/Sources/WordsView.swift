import ComponentKit
import FactoryKit
import LearningKit
import SpeechKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Every word of the selected language, filtered by stage. Tap a word to hear it; turn the phone face down and up to reveal translations.
public struct WordsView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @FetchAll private var words: [Word]

    @FetchOne private var archivedCount = 0

    @State private var stage: Stage?

    @State private var languages = [Locale.Language]()

    @State private var isTranslationHidden = true

    @State private var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.pronouncer) private var pronouncer

    private let onAddWord: () -> Void

    private let onOpenSettings: () -> Void

    public init(onAddWord: @escaping () -> Void, onOpenSettings: @escaping () -> Void) {
        self.onAddWord = onAddWord
        self.onOpenSettings = onOpenSettings
        self._words = FetchAll(Word.none)
        self._archivedCount = FetchOne(wrappedValue: 0, Word.none.count())
    }

    public var body: some View {
        NavigationStack {
            List {
                if !self.words.isEmpty {
                    StagePicker(words: self.words, selection: self.$stage)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }

                if self.archivedCount > 0, let language = self.settings?.selectedLanguage {
                    NavigationLink {
                        ArchivedWordsView(language: language)
                    } label: {
                        LabeledContent(WordsKitStrings.Words.archived) {
                            Text(self.archivedCount, format: .number)
                        }
                    }
                }

                Section {
                    ForEach(self.visibleWords) { word in
                        WordRow(word: word, isTranslationHidden: self.isTranslationHidden) {
                            self.pronouncer.speak(word.term, language: word.sourceLanguage)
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
                    }
                }
            }
            .overlay {
                if self.words.isEmpty, self.archivedCount == 0 {
                    ContentUnavailableView {
                        Label(WordsKitStrings.Words.Empty.title, systemImage: "character.book.closed")
                    } description: {
                        Text(WordsKitStrings.Words.Empty.description)
                    } actions: {
                        Button(WordsKitStrings.Words.Empty.action, action: self.onAddWord)
                            .buttonStyle(.glassProminent)
                    }
                }
            }
            .navigationTitle(self.settings?.selectedLanguage.titleWithFlag ?? "")
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem {
                    LanguageMenu(languages: self.languages, selection: self.languageBinding)
                }
                ToolbarSpacer(.fixed)
                ToolbarItem {
                    Button(WordsKitStrings.Words.settings, systemImage: "gear", action: self.onOpenSettings)
                }
            }
            .task(id: self.settings?.selectedLanguage) {
                await self.load()
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .onFaceDownAndUp {
                withAnimation {
                    self.isTranslationHidden.toggle()
                }
                Haptics.warning()
            }
            .errorAlert(self.$error)
        }
    }

    private var visibleWords: [Word] {
        guard let stage = self.stage else {
            return self.words
        }

        return self.words.filter { $0.stage == stage }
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
            try await self.$words.load(Word.active(in: language).order { $0.createdAt.desc() })
            try await self.$archivedCount.load(Word.archived(in: language).count())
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
