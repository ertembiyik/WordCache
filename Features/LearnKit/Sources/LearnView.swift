import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Today's practice for the selected language: due words, then new ones. Swipe right if you know it, left if you don't.
public struct LearnView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = LearnModel()

    @State private var languages = [Locale.Language]()

    /// Cards turned to their translation.
    @State private var flippedIDs = Set<Word.ID>()

    @Injected(\Container.vocabulary) private var vocabulary

    private let onOpenSettings: () -> Void

    public init(onOpenSettings: @escaping () -> Void) {
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                self.content
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LearnKitStrings.Learn.settings, systemImage: "gear", action: self.onOpenSettings)
                }
            }
            .task(id: self.settings?.selectedLanguage) {
                await self.model.load()
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .errorAlert(self.$model.error)
        }
    }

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
                CardContentView(
                    word: word,
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.flippedIDs.contains(word.id),
                ) {
                    self.flip(word)
                }
            }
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
            .padding(.bottom, 20)
            .onChange(of: session.id, initial: true) {
                self.flippedIDs = []
            }
            .id(session.id)
            .onChange(of: self.model.topWordID(in: session), initial: true) { _, _ in
                self.speakTopWord(in: session)
            }

        case .summary(let summary):
            LearnSessionSummaryView(summary: summary) {
                Task {
                    await self.model.load()
                }
            }
        }
    }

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

    private func flip(_ word: Word) {
        Haptics.selection()
        if self.flippedIDs.remove(word.id) == nil {
            self.flippedIDs.insert(word.id)
        }
    }

    private func speakTopWord(in session: LearnModel.Session) {
        guard self.settings?.speaksAutomatically == true, let word = self.model.topWord(in: session) else {
            return
        }

        self.model.pronounce(word)
    }

}

private struct CaughtUpView: View {

    let stats: LearningStats

    var body: some View {
        if self.stats.wordCount == 0 {
            ContentUnavailableView(
                LearnKitStrings.Learn.Empty.title,
                systemImage: "doc.append",
                description: Text(LearnKitStrings.Learn.Empty.description),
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
