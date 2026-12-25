import FactoryKit
import LearningKit
import SpeechKit
import SwiftUI
import WordModelKit

/// The game tab: a round of cards, then the score, or when the next game is.
struct WatchSessionView: View {

    /// Whether this page is the one on screen. Double Tap answers only then.
    let isSelected: Bool

    let language: Locale.Language?

    @State private var model = PracticeModel()

    @State private var isRevealed = false

    @State private var loadedLanguage: Locale.Language?

    @Injected(\Container.pronouncer) private var pronouncer

    var body: some View {
        // One container for every phase: on the switch itself, each phase change would run the loading task again, forever.
        ZStack {
            self.content
        }
        .containerBackground(self.tint.gradient.opacity(0.3), for: .tabView)
        .toolbar {
            WatchPageTitle(title: WatchLearnKitStrings.Learn.title)
            // On a card that shows the translation first, saying the word would give the answer away.
            if let card = self.activeCard, self.isRevealed || !card.isReversed {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        self.pronouncer.speak(card.word.term, language: card.word.sourceLanguage)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                    }
                    .accessibilityLabel(WatchLearnKitStrings.Words.pronounce)
                }
            }
        }
        // Reloads when the selected language changes, when a button asks for a round, or on returning to an untouched one.
        .task(id: SessionTrigger(isSelected: self.isSelected, language: self.language, request: self.model.roundRequest)) {
            let languageChanged = self.language != self.loadedLanguage
            if languageChanged {
                self.loadedLanguage = self.language
                self.isRevealed = false
                self.pronouncer.stop()
                await self.model.load()
            } else if self.isSelected, self.model.canStartOver, !self.isRevealed {
                await self.model.load()
            }
        }
        .onChange(of: self.isSelected) {
            if !self.isSelected {
                self.pronouncer.stop()
            }
        }
        .onDisappear {
            self.pronouncer.stop()
        }
        .alert(
            WatchLearnKitStrings.Common.error,
            isPresented: Binding { self.model.error != nil } set: { _ in self.model.error = nil },
        ) {
            Button(WatchLearnKitStrings.Common.ok) { }
        } message: {
            Text(self.model.error?.localizedDescription ?? "")
        }
    }

    private var activeCard: PracticeModel.Card? {
        guard case .session(let session) = self.model.phase else {
            return nil
        }
        return session.currentCard
    }

    /// The page takes the card's stage colour, and green once there is nothing left to answer.
    private var tint: Color {
        switch self.model.phase {
        case .loading, .failed:
            .clear
        case .session(let session):
            session.currentCard?.word.stage.color ?? .clear
        case .caughtUp, .summary:
            Stage.mastered.color
        }
    }

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()

        case .caughtUp(let stats):
            PlaceholderView(
                .caughtUp,
                title: WatchLearnKitStrings.Learn.CaughtUp.title,
                description: stats.nextReviewAt.map {
                    WatchLearnKitStrings.Learn.nextReview($0.formatted(.relative(presentation: .named)))
                },
            )

        case .session(let session):
            if let card = session.currentCard {
                WatchCardView(card: card, isRevealed: self.isRevealed, isSelected: self.isSelected) {
                    self.isRevealed.toggle()
                } onGrade: { grade in
                    self.isRevealed = false
                    self.pronouncer.stop()
                    Task {
                        await self.model.gradeCurrent(grade)
                    }
                }
            }

        case .summary(let summary):
            WatchSummaryView(summary: summary, isSelected: self.isSelected) {
                self.isRevealed = false
                self.model.startRound()
            }

        case .failed:
            LoadFailedView {
                self.model.startRound()
            }
        }
    }

}

private struct SessionTrigger: Hashable {
    let isSelected: Bool
    let language: Locale.Language?
    let request: Int
}
