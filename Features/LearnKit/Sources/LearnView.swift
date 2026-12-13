import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Today's practice for the selected language: due words, then new ones. Swipe right if you know it, left if you don't.
/// What sits under the summary's button comes from the app, since features don't import each other. On a Mac it is the
/// window's content with no stack or language menu of its own: the app's window has both.
public struct LearnView<SummaryAccessory: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = LearnModel()

    @State private var languages = [Locale.Language]()

    /// Cards turned to their translation.
    @State private var flippedIDs = Set<Word.ID>()

    /// The Mac's keys and buttons answer through this; nothing sets it on iOS.
    @State private var command: CardSwipeCommand?

    /// Set once a round has been played: the next round's cards deal in, the first round's are simply there.
    @State private var dealsIn = false

    @Injected(\Container.vocabulary) private var vocabulary

    private let summaryAccessory: () -> SummaryAccessory

    public init(packID: UUID, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self._model = State(initialValue: LearnModel(packID: packID))
        self.summaryAccessory = summaryAccessory
        #if os(iOS)
        self.onOpenSettings = { }
        #endif
    }

    #if os(iOS)
    private let onOpenSettings: () -> Void

    public init(onOpenSettings: @escaping () -> Void, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self.onOpenSettings = onOpenSettings
        self.summaryAccessory = summaryAccessory
    }

    public var body: some View {
        if self.model.packID != nil {
            VStack(spacing: 0) { self.content }
                .animation(.smooth(duration: 0.3), value: self.isSummary)
                .task { await self.model.load() }
                .errorAlert(self.$model.error)
        } else {
            NavigationStack {
                VStack(spacing: 0) {
                    self.content
                }
                .animation(.smooth(duration: 0.3), value: self.isSummary)
                .inlineNavigationTitle()
                .toolbar {
                    LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(LearnKitStrings.Learn.settings, systemImage: "gear", action: self.onOpenSettings)
                    }
                }
                .task(id: [self.settings?.selectedLanguage.id, self.settings?.showPackWords.description]) {
                    await self.model.load()
                }
                .task {
                    self.languages = await SupportedLanguages.load()
                }
                .errorAlert(self.$model.error)
            }
        }
    }
    #else
    public init(@ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self.summaryAccessory = summaryAccessory
    }

    public var body: some View {
        VStack(spacing: 0) {
            self.content
        }
        .animation(.smooth(duration: 0.3), value: self.isSummary)
        .task(id: [self.settings?.selectedLanguage.id, self.settings?.showPackWords.description]) {
            await self.model.load()
        }
        .errorAlert(self.$model.error)
    }
    #endif

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()
                .frame(maxHeight: .infinity)

        case .caughtUp(let stats):
            CaughtUpView(stats: stats)

        case .session(let session):
            CardSwipeView(items: session.words) { word, progress, direction in
                let isReversed = session.reversedIDs.contains(word.id)
                FlashcardView(
                    front: isReversed ? word.translation : word.term,
                    back: isReversed ? word.term : word.translation,
                    tint: session.tints[word.id] ?? CardTint(id: word.id),
                    example: self.example(for: word, in: session),
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.flippedIDs.contains(word.id),
                ) {
                    self.flip(word)
                }
                .contextMenu {
                    if self.example(for: word, in: session) != nil {
                        Button(LearnKitStrings.Learn.removeExample, systemImage: "text.quote") {
                            self.model.removeExample(for: word)
                        }
                    }
                    Button(LearnKitStrings.Learn.archive, systemImage: "archivebox") {
                        Task {
                            await self.model.remove(word, deleting: false)
                        }
                    }
                    Button(LearnKitStrings.Learn.delete, systemImage: "trash", role: .destructive) {
                        Task {
                            await self.model.remove(word, deleting: true)
                        }
                    }
                }
            }
            .commanded(by: self.command)
            .dealingIn(self.dealsIn)
            .onTap { word in
                self.flip(word)
            }
            .onSwipeEnd { word, direction in
                self.model.grade(word, direction == .right ? .remembered : .forgot)
            }
            .onThresholdPassed {
                Haptics.selection()
            }
            .onNoMoreCardsLeft {
                Task {
                    await self.model.finish()
                }
            }
            #if os(macOS)
            // A card, not a wall: the window can be any size.
            .frame(maxHeight: 520)
            .frame(maxHeight: .infinity)
            #endif
            .padding(.bottom, 20)
            .onChange(of: session.id, initial: true) {
                self.flippedIDs = []
            }
            .id(session.id)
            .transition(.identity)

            #if os(macOS)
            PracticeControls { action in
                self.command = CardSwipeCommand(action)
            }
            .padding(.bottom, 24)
            #endif

        case .summary(let summary):
            LearnSessionSummaryView(summary: summary, isPack: self.model.packID != nil) {
                self.dealsIn = true
                Task {
                    await self.model.load()
                }
            } accessory: {
                self.summaryAccessory()
            }
            .transition(.blurReplace)
        }
    }

    #if os(iOS)
    private var languageBinding: Binding<Locale.Language> {
        Binding {
            self.settings?.selectedLanguage ?? Locale.Language(identifier: "en")
        } set: { language in
            do {
                try self.vocabulary.updateSettings { $0.selectedLanguage = language }
            } catch {
                self.model.error = error
            }
        }
    }
    #endif

    /// Drives the fade between a round and its summary.
    private var isSummary: Bool {
        if case .summary = self.model.phase {
            return true
        }

        return false
    }

    private func example(for word: Word, in session: LearnModel.Session) -> FlashcardExample? {
        guard let example = session.examples[word.id], let sentence = example.sentence else {
            return nil
        }
        return FlashcardExample(text: sentence, translation: example.translation, generated: example.source == .generated)
    }

    private func flip(_ word: Word) {
        Haptics.selection()
        if self.flippedIDs.remove(word.id) == nil {
            self.flippedIDs.insert(word.id)
        }
    }

}

private struct CaughtUpView: View {

    let stats: LearningStats

    private static var emptyDescription: String {
        #if os(iOS)
        LearnKitStrings.Learn.Empty.description
        #else
        LearnKitStrings.Learn.Empty.macDescription
        #endif
    }

    var body: some View {
        if self.stats.wordCount == 0 {
            ContentUnavailableView(
                LearnKitStrings.Learn.Empty.title,
                systemImage: "doc.append",
                description: Text(Self.emptyDescription),
            )
        } else {
            ContentUnavailableView {
                Label(LearnKitStrings.Learn.CaughtUp.title, systemImage: "checkmark.seal")
            } description: {
                if let next = self.stats.nextReviewAt {
                    Text(LearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                }
            }
        }
    }

}
