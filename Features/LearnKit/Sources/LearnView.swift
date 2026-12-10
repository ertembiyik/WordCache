import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// Today's practice for the selected language: due words, then new ones. Swipe right if you know it, left if you don't.
/// What sits under the summary's button comes from the app, since features don't import each other.
public struct LearnView<SummaryAccessory: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var model = LearnModel()

    @State private var languages = [Locale.Language]()

    /// Cards turned to their translation.
    @State private var flippedIDs = Set<Word.ID>()

    @Injected(\Container.vocabulary) private var vocabulary

    private let onOpenSettings: () -> Void

    private let summaryAccessory: () -> SummaryAccessory

    public init(onOpenSettings: @escaping () -> Void, @ViewBuilder summaryAccessory: @escaping () -> SummaryAccessory) {
        self.onOpenSettings = onOpenSettings
        self.summaryAccessory = summaryAccessory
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
                let isReversed = session.reversedIDs.contains(word.id)
                FlashcardView(
                    front: isReversed ? word.translation : word.term,
                    back: isReversed ? word.term : word.translation,
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.flippedIDs.contains(word.id),
                ) {
                    self.flip(word)
                }
                .contextMenu {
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

        case .summary(let summary):
            LearnSessionSummaryView(summary: summary) {
                Task {
                    await self.model.load()
                }
            } accessory: {
                self.summaryAccessory()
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
